# Feature Specification: R02-G25-03 — Starlight Surveyors: procedural materials and hero renderer

**Feature Branch**: `543-starlight-surveyors-procedural-materials-and-hero-renderer` (spec directory only; work on
`main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G25-03 (migration ledger, game feature of experience R02-G25) · ID namespace FR-R02G2503-###,
SC-R02G2503-###, T-R02G2503-###

**Input**: User description: the archived R02-G25-03 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Render signature geometry and materials entirely in shaders and generated meshes" for Starlight Surveyors (code-only
hero: "geometric constellations crystallizing into a radiant planetary instrument"), with the canonical overrides of
ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/543-starlight-surveyors-procedural-materials-and-hero-renderer`;
  FR-R02G2503-###, SC-R02G2503-###, T-R02G2503-###.
- **Packaging (ADR-0009):** the source's `Apps/StarlightSurveyors` becomes the experience target
  `StarlightSurveyorsExperience` (with its tests) in `Packages/ExperiencesRound02/StarlightSurveyors/Experience` beside
  the existing `StarlightSurveyorsCore` (the source's `Packages/GameModules/StarlightSurveyorsCore`); the experience
  `r02-g25.starlight-surveyors` (free) is registered in the catalog as a candidate (not available) and linked into the
  one app, as Crystal Quarry was at R02-G24-03; it becomes available only at its gate X-R02-G25. No app target, bundle
  identifier, XcodeGen scheme or per-game store listing is created.
- **Superseded parts of the source prompt:** price and "no IAP" (free under the shared purchase controller); the Round 2
  lock, the per-round device campaign and the prior-round device prerequisites (ImplementationLock-100); "content count
  82" (the catalog's "82 solver-certified stages") is a milestone figure — the catalog is the 100 certified levels of
  R02-G25-02, as features 541 and 542 recorded. **Device-only items:** frame-time and thermal budgets on D1/D2/D3,
  recorded as `{device}` tasks for after ImplementationLock-100. **Owner-only items:** none.
- **Shared features used:** R02-F05 (procedural mesh compiler and validation), R02-F06 (shader parameters and safe GL ES
  compilation), R02-F07 (emissive and glow passes), R02-F09 (instanced points and beams), R02-F10 (non-colour clues)
  and the shared custom-shader mesh renderer added at R02-G01-03, through the existing VisualCore packages; the kernel
  of R02-G25-01 (poses of the observatory's three gimbals and the zoom, the literal sine table and the camera basis
  R = Rz·Ry·Rx, stars of kinds designated, bright and plain, lenses on the viewport, checkpoints of star–lens pairs,
  locks, the commit judge and the alignment report) and the 100 certified levels of R02-G25-02 (with their witnesses
  and pinned catalog digest); this gate starts after R02-G25-02 is recorded.
- **Model:** feature 533 (Crystal Quarry's hero renderer and experience, as recorded at R02-G24-03), itself modelled on
  features 523, 513 and 503.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
533's answers where the games agree. Facts checked in code (read-only, 2026-11-29): the kernel of R02-G25
(`Packages/ExperiencesRound02/StarlightSurveyors/Core`, five files: error, level, play, puzzle, sky) provides the level
(`StarlightSurveyorsLevel`: 2 … 24 stars of kinds `plain`, `designated` (1 … 8) and `bright` (0 … 4) with whole-number
directions −1024 … 1024; 1 … 8 lenses (Lx, Ly −256 … 256, radius 4 … 128, |Lx| + r ≤ 256 and |Ly| + r ≤ 256) on the
normalized square viewport; near 1 … 256; 1 … 7 zooms from the quarters 4, 5, 6, 8, 10, 12, 16; 1 … 3 turnable gimbals;
1 … 6 checkpoints of 1 … 4 star–lens pairs; budget 1 … 24; tutorial flag), the pose (x and z 0 … 71 wrapping, y −17 …
17, 5° steps, zoom in quarters), the literal sine table at scale 16 384 and the basis R = Rz·Ry·Rx, the camera
coordinates c and the exact law u = q·c_x/(4d), v = q·c_y/(4d), inside the viewport ⟺ q·|c_x| ≤ 4d ∧ q·|c_y| ≤ 4d,
inside a lens ⟺ (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)² ≤ (d·r)² (the lens in 256ths of the viewport's half width), the
report (`StarlightSurveyorsReport`: locked checkpoint reports with pose, per-pair camera, projected, inside-viewport,
edge, overshoot, u, v, residual, error and inside-lens verdict, and glare; the `preview`; the first failure `depth` or
`edge` (code `viewport`), `aperture`, `glare` or `unfinished`), the play (`StarlightSurveyorsPlay`: actions `turn(axis,
step)` and `zoom(step)` spend one action, `lock`, `unlock` and `commit` spend none; the commit ends the level `won` or
`failed`; undo also from `failed`; `replay(level:records:)`) and words for every star, lens, pair, failure and progress;
refusals carry `r02-g25.*` codes (`level`, `action` with payloads `axis`, `range`, `zoom`, `lock`, `unlock`, `undo`,
`redo`, `budget`, `stage`, `stale`, `newer-schema`, `malformed`, `generation`, `witness`). `StarlightSurveyorsCore`
depends only on VisualCoreSimulation and VisualCoreMath. Its `Core/Content` (catalog, difficulty, generator, manifest,
solver, witness) adds the 100 certified levels whose witnesses hold the plan (turns, zooms and locks, then `commit`) and
the candidates `skipped`; the catalog digest pinned by R02-G25-02 is
`c96489928486697434c08de96a6e22bfac4267aa47fdb4d39cd6c81ae3696e53` (measured 2026-11-29), copied into the registration
at implementation. Crystal Quarry is the model: its adapter, snapshot, geometry, shaders and scenarios in
`CrystalQuarry/Core/Presentation/` and its experience, presenter, board scene and controls in `CrystalQuarry/Experience`
(presenter probes the two upper backdrop corners, class `dark`; quality levels equal to the Core's `qualityTiers`;
programs of at most 16 vec4 uniforms). The shared rendering used is `ShaderMeshRenderer` with the shared unlit fallback,
`InstancedMeshRenderer`, `BeamRenderer` and the VisualCoreEffects passes. The scenario manifest format
(`CrystalQuarry/scenario-manifest.json`: `controls`, `experience`, `kind`, `round`, `scenarios`, `schema`; entries of
action, result and steps, with results `accepted`, `action.rule.<code>`, `action.out-of-range`; the nine standard
scenarios, `full-playthrough`, `hero`, `acceptance-001` … `080`, three fixtures, 94 in all) is followed.
`ExperienceRegistry.candidates` is empty; `AppModelTests` uses `r02-g25.starlight-surveyors` as its synthetic
unregistered candidate. `planning_index.py prompt --feature R02-G25-03 --stage clarify` gives the archived prompt
(round2.md:28439); the archived matrix has rows R2-G25-QA-001 … 080 (row 1 level 083, row 5 011, row 10 046, row 11 053,
row 18 002, i.e. (7 · (r − 1) + 82) mod 100 + 1; commands cycle `commit alignment`, `rotate observatory`, `align
aperture`, `move sightline`, `inspect parallax`, paired with `viewpoint affects win`, `bright rays obscure aperture`,
`gimbal lock from Euler controls`, `negative depth projection`, `unreachable target ray`); the catalog's design gives
the palette "deep ink, pearl rays and gold gears", the geometry "procedural star sprites as points, gimbal meshes and
ray tubes" and the timestep 0.008333 s.

- Q: Where exactly is everything in the scene, how does the kernel's frame map to it, and what is the camera? → A: scene
  axes x right, y away from the camera, z up; an explicit transform adapter maps a kernel vector (x, y, z) (right, up,
  forward; left-handed) to the scene's (x, z, y), so right, up and forward keep their meaning; it is used only for the
  sky anchors and the ring orientations, never to place a star on the plate. The instrument centre is O = (0, 0, 1.0).
  The viewport plate is the kernel's square viewport: x −0.5 … 0.5, z 0.5 … 1.5 in the plane y = 0, the kernel's (u, v)
  drawn at (0.5·u, −0.004, 1.0 + 0.5·v) (+u right, +v up; the fractions become floating point only here); a lens (Lx,
  Ly, r) is a ring of line width 0.008 centred at (0.5·Lx/256, 1.0 + 0.5·Ly/256) with radius 0.5·r/256 (0.0078 … 0.25),
  so a star centre lies within the ring's centre line exactly when the kernel's verdict holds (up to float rounding),
  and the ring's solid or dashed state is the kernel's verdict, never the drawn geometry; a round gold bezel (radius
  0.74 … 0.80 around O, y = 0.002) frames the plate. The three gimbal rings are tubes of radius 0.025 around circles of
  radius 1.06 (outer, gimbal z), 0.96 (middle, y) and 0.86 (inner, x) about O, each a circle in the kernel's x–y plane
  turned by Rz(z), Rz(z)·Ry(y) and Rz(z)·Ry(y)·Rx(x) built from the kernel's literal sine table converted to floating
  point for drawing only (no star position comes from them), with 72 gear teeth on the outer edge, an angle tick every
  30° on the inner edge (the zero tick longer) and pivots; a gimbal the level holds fixed is drawn at 60 % brightness
  with square pivots. A designated star's sky anchor is O + 1.4·ŵ (ŵ its direction through the adapter, normalised), a
  pearl pinpoint of radius 0.012; plain and bright stars have none. Painter's order with depth testing off and no face
  culling, in three draw calls (Q3): the instrument mesh — the backdrop first (a quad perpendicular to the view axis, a
  still vertical gradient from ink low #0B1022 at the bottom to ink high #03050C at the top, per fragment, the same at
  every tier), the gimbal rings outer, middle, inner (always behind the plate), bezel and plate, lens rings in level
  order, constellation lines, ray tubes (swept tubes of radius 0.006 from each anchor to its plate point: the preview's
  pairs while playing, every locked checkpoint's pairs from the commit report after a commit; a pair outside the
  viewport ends at its edge marker's rim point and a pair not beyond the near depth has no tube), gap lines and
  failure marks, and the gauges; the sprite mesh — stardust and sky anchors (those behind the plate skipped where they
  overlap the bezel disc), ghost markers of the locked checkpoints (only for pairs inside the viewport), plain stars,
  bright stars with halo and glare cross, designated stars, edge markers, tray markers and sparkle (so plain and bright
  stars and ghost markers lie over the ray tubes); the glow, additive, last.
  Sprites on the plate: a designated star a four-ray star of radius 0.035; a bright star a disc of radius 0.03 inside a
  dashed halo ring 0.05 … 0.058; a plain star a round point of radius 0.016; a ghost marker a hollow diamond of 0.02
  with its checkpoint's number as 1 … 6 dots; an edge marker a pearl chevron of 0.03 pointing outward at the rim point
  (±1, clamp(v, −1, 1)) for right or left and (clamp(u, −1, 1), ±1) for top or bottom of the kernel's u, v and edge (a
  clamp of the kernel's values, never a projection). Plain and bright stars come from the kernel's sky at the current
  pose by the same exact (u, v) law; one outside the viewport or not beyond the near depth is not drawn. The gauge plate
  lies in the plane y = 0 below the instrument, x −1.0 … 1.0, z −1.0 … −0.5 (gauge plate #121829): the zoom dial at the
  left (a half ring of radius 0.18 centred at x = −0.75, z = −0.9, one segment per zoom of the level, those up to the
  current zoom lit and the current one wider), the checkpoint pips at z = −0.62 (x −0.45 … 0.95, one per checkpoint,
  filled when locked, diameter min(0.06, 1.4 / (2 · count))), the behind tray at z = −0.75 (a hollow pearl marker per
  required preview star not beyond the near depth) and the actions bars at z = −0.9 (each 1.4 / budget wide with a gap
  of a fifth, 0.04 tall, lit for the actions left). The camera is a fixed authored perspective (eye (0, −5.6, 0.9)
  looking at (0, 0, 0.7)) fitted to the box x −1.45 … 1.45, y −1.45 … 1.45, z −1.05 … 2.45 (sky anchors at 1.4 from O,
  rings to 1.09, sparkle to 1.45, gauges to z = −1.0) with a 5 % margin for aspect 0.4 … 2.5. Nothing drawn is consulted
  by the rules. Impact: FR-R02G2503-001, 002, 003, 006; SC-R02G2503-003.
- Q: Which materials and palette are used, how are the non-colour twins drawn, and how close must colours be? → A:
  materials are computed in the fragment shaders, never sampled: the deep-ink sky of Q1; star volumes — a designated
  star pearl with brightness (1 − (d/R)²)² plus four rays along the plate's axes, a bright star gold-white with its
  dashed halo, a plain star a dim round point, twinkling ±15 % from a fixed hash at `level-0` and `level-1`; gold gears
  — gold #D4A443 mixed toward gold deep #7A5A1E by the facing to a key light at direction (−0.4, −0.6, 0.7) with a Blinn
  highlight toward gold highlight #FFE3A1 on the rings, teeth and bezel; the plate #10162B with rim #2A3150; glowing
  triangulation rays — the ray tubes emissive pearl ray #F4EEFC at 70 % while playing and 100 % after a won commit, with
  a slow pulse running toward the plate; lens rings #8FA8D0 dashed (16 dashes centred every 22.5°) while the kernel says
  the star is outside, lens held #D8F4FF solid with glow while inside; projection-matched constellations — lines 0.004
  wide at 35 % of constellation #B9B2E0 between the preview's pairs in pair order, closing the loop for three or more
  and adding the diagonal of pairs 1 and 3 for four (a triangulation), drawn only between pairs inside the viewport at
  the kernel's (u, v); after a won commit every checkpoint's lines turn solid, 0.008 wide and faceted, blazing toward
  glow #FFF4DC with the crystal fraction f (Q3) while the lenses blaze and the rings radiate; ghost markers #5B6488. The
  twins are those of the edge cases plus: a fixed gimbal dimmed with square pivots, an off-viewport star a chevron, a
  star behind the near depth a hollow tray marker, ghost markers numbered by dots, so no information is carried by hue
  only. Palette: ink low #0B1022, ink high #03050C, stardust #9AA6D6, gold #D4A443, gold deep #7A5A1E, gold highlight
  #FFE3A1, plate #10162B, plate rim #2A3150, lens ring #8FA8D0, lens held #D8F4FF, pearl #E9E4F7 (designated stars,
  anchors, edge and tray markers), pearl ray #F4EEFC, bright star #FFE7A8, bright halo #FFC86B, plain star #6F7896,
  constellation #B9B2E0, ghost #5B6488, gauge plate #121829, tick #E0E6EE, pip #D4A443, zoom lit #FFE3A1, zoom unlit
  #2A3048, actions lit #E8C26A, actions unlit #2A2E38, broken #C34CFF, glow #FFF4DC. The CPU palette
  (`StarlightSurveyorsPalette`) and the shader constants are the same values (a source test compares them). Colour
  bounds for the frame checks are in luminance and channel differences on 0 … 1 values, as feature 533: at least 0.15 …
  0.3 brighter, at least 0.05 different, at least 0.08 of one channel above another, and a backdrop patch within 0.06 of
  its gradient colour (Q5). Impact: FR-R02G2503-002, 006, 010; SC-R02G2503-001.
- Q: What do the three quality tiers change, what limits hold, what happens on a shader failure, and how does a commit
  animate? → A: `level-0` (richest): rings of 96 segments around by 12 around the tube, ray tubes of 24 segments by 8,
  star volumes with rays and twinkle, 48 sparkle points (hashed twinkles on locked stars and held lenses, more after a
  win), 64 stardust motes (inside the sky shell, outside the plate and gauge plate, never in the outer tenth of the
  frame), 2 glow shells around designated stars, held lenses, ray tubes and won constellations; `level-1`: rings 48 by
  6, tubes 12 by 6, rays and twinkle, 24 sparkle, 32 dust, 1 shell; `level-2` (the design's "Tier 0, D3-safe"): rings 24
  by 4, tubes 6 by 3, flat star sprites of the same shapes (no falloff, no twinkle), no sparkle, no dust, no glow. The
  backdrop, ring circles, angles and ticks, bezel, plate, lens rings, sprite centres, sizes and shapes, constellation
  lines, tube centre lines, markers, gauges, actions bars and colours are the same at every tier. Levels are ordered
  richest first; the Core's `qualityTiers` equals the presenter's levels; `qualityProfile` gives element share =
  (sparkle + dust) / 112 (1, 0.5, 0), iteration share = ring segments / 96 (1, 0.5, 0.25) and effect passes = glow
  shells (2, 1, 0); the presenter logs each tier change with its reason. Limits, checked on the extreme level (24 stars
  with 8 designated and 4 bright, 8 lenses, 6 checkpoints of 4 pairs, three turnable gimbals, 7 zooms, budget 24, every
  checkpoint locked and committed so 24 tubes): instrument-mesh vertices at most 24 000 (`level-0`), 12 000 (`level-1`)
  and 6 000 (`level-2`), sprite-mesh vertices (camera-facing quads of 4: stars, anchors, ghosts, markers, sparkle, dust)
  at most 1 200, glow-mesh vertices at most 3 000, draw calls 3, 3 and 2 (instrument, sprites, glow); every vertex,
  normal and uniform finite and inside the fitted box. The presenter draws from an immutable
  `StarlightSurveyorsSceneSnapshot` (the key entity, with the crystal fraction f) made by the adapter; it never holds
  the kernel and re-judges nothing. The gimbals always stand at the kernel's angles (no easing at any setting), so the
  drawn pose is the kernel's. The crystal fraction f is presentation state of the adapter (never in the digest): 0 while
  playing and after a failed commit, after a won commit smoothstep of (time − committedAt) / 0.5 s clamped to 0 … 1,
  committedAt the presentation time of the first snapshot drawn after the commit; 1 under Reduce Motion, in the settled
  frame the frame checks draw and after a restore of a won play; 0 again after undo, `level.next`, reset and restore of
  a playing trace. If a program fails to compile or link, the scene draws the `level-2` geometry unlit with the shared
  unlit mesh renderer, keeps `fallbackReason` and keeps running; tier changes go to its `tierLog`; a zero-size view
  draws nothing; a memory warning releases the meshes, rebuilt on the next frame. Reduce Motion stops twinkle, sparkle,
  stardust and the ray pulse and sets f to 1 (`u_motion` 0); Reduce Flashing caps the glow gain and the constellations'
  blaze (`u_glowLimit`); no flash is drawn at any tier. While playing, the preview's verdicts show as solid or dashed
  lenses and a preview glare as a cross in bright halo; a failure (only in stage `failed`) marks the failing element in
  the broken colour: depth — the star's tray marker; edge — its edge marker; aperture — the star, a gap line from it to
  the nearest point of its lens ring, and that ring; glare — the bright star's cross and the lens; unfinished — the
  first unlocked checkpoint's pip outline; the failure text names it, as the kernel's `failureDescription` does. Impact:
  FR-R02G2503-003, 004, 007, 010; SC-R02G2503-001, 002, 003.
- Q: What does the adapter accept, how are the five illegal acceptance conditions mapped to refusals, and what does the
  manifest hold? → A: the adapter (`StarlightSurveyorsExperienceCore`, experience id `r02-g25.starlight-surveyors`)
  prepares certified level (seed mod 100) + 1 from its table of certified candidate indices (each R02-G25-02 witness's
  `skipped`; the whole catalog only if that candidate no longer certifies), begun with its tutorial dismissed so the
  play is `playing`; seed 0 opens level 1. Controls: `gimbal.turn [axis, step]` (axis 0 … 2 for x, y, z; step −1 … 1),
  `zoom.step [step]` (−1 … 1), `checkpoint.lock`, `checkpoint.unlock`, `alignment.commit`, `play.undo`, `play.redo` and
  `level.next` (the next certified level with a fresh play, 100 wraps to 1 until progression at R02-G25-05), lower-case
  ids only, whole numbers only (`r02-g25.not-whole` otherwise). The engine refuses values outside the declared ranges
  (`action.out-of-range`); a step of 0 is refused `r02-g25.step` without touching the kernel; the kernel refuses a turn
  of a fixed gimbal, y past ±17, a zoom past either end of the list, a lock with every checkpoint locked, an unlock with
  none and nothing to undo or redo with `r02-g25.action`, a turn or zoom with no action left with `r02-g25.budget` and
  anything outside `playing` (undo also in `failed`) with `r02-g25.stage`; every action is applied with the play's
  fingerprint, so `r02-g25.stale` cannot arise; a refused action changes nothing. Digest (domain
  `r02-g25.starlight-surveyors.v1`) and snapshot schema 1 `{level, records}` (sorted keys, restored by
  `StarlightSurveyorsPlay.replay`, `StarlightSurveyorsRestoreRefusal` for a damaged payload, a level outside 1 … 100 or
  a refused trace) are as the Assumptions state; outcome `won` or `failed` while the play is in that stage, else nil.
  The scenario manifest `Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json` (kind `game`, round 2,
  schema 1, the eight controls) has the nine standard scenarios, `full-playthrough` (levels 1, 2 and 3 won with
  `level.next` between), `hero` (the witness plan of level 1 and `alignment.commit`: won, every checkpoint locked, drawn
  at f = 1), `acceptance-001` … `acceptance-080` (row r opens level (7 · (r − 1) + 82) mod 100 + 1 with seed level − 1,
  so the 80 rows visit 80 distinct levels; eight families of ten after the matrix's areas; the legal command and its
  illegal condition cycle as the matrix pairs them: commit alignment — the witness plan and `alignment.commit` (won),
  then viewpoint affects win — `gimbal.turn [a, 1]`, a the first turnable gimbal, after the level ended
  (`r02-g25.stage`); rotate observatory — `gimbal.turn [a, s]` with s = 1 (−1 when a is y at +17), then bright rays
  obscure aperture — `checkpoint.unlock` with no checkpoint locked (`r02-g25.action`); align aperture — `zoom.step [1]`
  below the largest zoom of the list, `zoom.step [−1]` at it, `checkpoint.lock` on a level with one zoom, then gimbal
  lock from Euler controls — `gimbal.turn [1, 18]`, a jump of gimbal y to ±90° (`action.out-of-range`); move sightline —
  the witness plan's first action, then negative depth projection — `zoom.step [0]`, a zoom of factor zero
  (`r02-g25.step`); inspect parallax — `checkpoint.lock` then `checkpoint.unlock` (nothing spent, the opening digest
  back), then unreachable target ray — turns of the first turnable gimbal alternating s and −s (s as above) that spend
  the whole budget, then one more (`r02-g25.budget`)) and the fixtures `fixture-level-1-solved`, `fixture-commit-fails`
  (the opening commit fails `unfinished`) and `fixture-undo-redo`; every certified action comes from the level's witness
  plan; results are recorded as `accepted`, `action.rule.r02-g25.<code>` or `action.out-of-range`, as Crystal Quarry's
  manifest does. Vertex streams as feature 533: `a_uv.x` = material code + 0.25 · value + 0.5 when broken; flats cut out
  by signed distance; a solid carries its unit normal. Programs (instrument, sprites, glow) are GLSL ES 3.00 with at
  most 16 vec4 uniforms, no texture samplers and only bounded loops; twinkle, sparkle, dust and the pulse come from a
  fixed hash, never a random source. Impact: FR-R02G2503-003, 005, 008, 010, 011; SC-R02G2503-002, 004, 006.
- Q: How are rendered frames checked, and how is the candidate registered and packaged? → A: the Core's CPU reference
  projects through the same authored camera every drawn star's plate point (from the kernel's u, v), each lens ring's
  four compass points (always on a dash), the bezel's four compass points (radius 0.77), the plate's four corners inset
  0.04, every checkpoint pip, the first actions bar and the gauge plate's left margin (x = −0.97, z = −0.75), and gives
  the palette. Simulator tests render offscreen at 1,152 × 768 at levels 1, 21, 41, 61 and 81 at each tier, twice per
  level — at opening (playing) and after the witness plan's commit (won, f = 1) — and sample only points at least 6
  pixels from every element drawn after them (the position tolerance), taking an element's first qualifying candidate
  point; a star or lens with none is skipped, while the plate, bezel, gauge plate and backdrop must qualify. Checks: the
  plate point has luminance below 0.25 and differs from the backdrop there by at least 0.05; the bezel point has red
  above blue by at least 0.08 (gold); every designated star centre is brighter than the plate by at least 0.3 (pearl);
  every bright star centre is brighter than the plate by at least 0.3 with red above blue by at least 0.08; every plain
  star centre inside the viewport is brighter than the plate by at least 0.15; every lens point differs from the plate
  by at least 0.05; at opening the first actions bar has red above blue by at least 0.08; the gauge plate's left margin
  differs from the backdrop by at least 0.05; after the commit every pip has red above blue by at least 0.08 (filled,
  gold) and every lens point of every checkpoint is brighter than the plate by at least 0.3 (held); and the median of a
  9 × 9 pixel backdrop patch in an upper corner matches the gradient colour at its height within 0.06; in the unlit
  fallback each sampled element matches its flat palette colour within 0.1. The presenter's `probes(_:)` are the two
  upper backdrop corners (0.02, 0.02) and (0.98, 0.02), class `dark` (both ink colours have Rec. 709 luma below 40 of
  255; nothing is drawn above z = 2.45 or inside the 5 % margin). `Catalog/registrations.json` gains
  `r02-g25.starlight-surveyors` (tier free; capabilities of at most 40 characters: "Turn a three-gimbal observatory",
  "Align starlight through every lens", "Exact whole-number projection", "100 solver-certified levels", "Three quality
  levels, same rules"; quality tiers `level-0` … `level-2`; the palette #03050C, #10162B, #E9E4F7, #D4A443, #0B1022; the
  scenario manifest of Q4; no permissions; a summary of at most 300 characters; content facts: 100 levels and the
  catalog digest pinned by R02-G25-02), and the bundled catalog is rebuilt from it with `available: false`. The package
  gains `StarlightSurveyorsExperience` (iOS only, `Packages/ExperiencesRound02/StarlightSurveyors/Experience`:
  experience, presenter, instrument scene, controls) and `StarlightSurveyorsExperienceTests`
  (`…/StarlightSurveyors/ExperienceTests`) with the dependencies of Crystal Quarry's at R02-G24-03 (without the audio
  products added at R02-G24-06); the adapter, snapshot, tier, palette, geometry, shaders and scenarios live in
  `StarlightSurveyors/Core/Presentation/` inside `StarlightSurveyorsCore`, which gains VisualCoreScenes,
  VisualCoreExperience, VisualCoreDiagnostics and VisualCorePersistence (and its tests the first three), so the kernel's
  source scans and files stay unchanged and the Core still runs with `swift test` on the host. `project.yml` links
  `StarlightSurveyorsCore` and `StarlightSurveyorsExperience`; `ExperienceRegistry.candidates` gains
  `starlightSurveyors` (examples none at schema 1, `openingSeed` 0, the scenario manifest in debug and automation
  builds), outside `all` until X-R02-G25; `AppModelTests` switches its synthetic unregistered candidate to
  `r03-g01.harmonic-helix`. New names avoid the dependency audit's denylist. Impact: FR-R02G2503-006, 008, 009;
  SC-R02G2503-001, 004, 005.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Watch constellations crystallize into a radiant planetary instrument (Priority: P1) 🎯

A player opens Starlight Surveyors and sees, against deep ink, a brass-gold observatory of three nested gimbal rings
(outer, middle and inner, each turned to the kernel's angle) around a round gold bezel framing the square viewport
plate. On the plate the sky is projected exactly as the kernel projects it at the current pose: designated stars as
pearl star sprites with rays, bright stars as larger gold-white sprites with a warning halo, plain stars as small dim
points, and the level's lenses as rings on the plate. Pearl ray tubes run from each designated star of the next
checkpoint to the place where it lands on the plate, and faint triangulation lines join the designated stars of that
checkpoint into a constellation. As the gimbals turn and the zoom changes, the stars step across the plate; a star
inside its lens makes the lens ring glow, and locked checkpoints are shown as filled pips. When the commit wins, every
checkpoint's constellation crystallizes: its lines become solid, its lenses blaze and the instrument radiates, while the
zoom, the checkpoints locked and the actions left are shown below the instrument.

**Why this priority**: the hero scene is the game's identity and the first thing a player sees.

**Independent Test**: on the simulator the experience opens a certified level and renders a frame whose gimbal rings,
viewport plate, lenses, stars, ray tubes, constellation lines, checkpoint pips and actions bars are where a CPU
reference of the same snapshot says they are, in the stated colours.

**Acceptance Scenarios**:

1. **Given** a certified level, **When** the experience opens it, **Then** a frame is rendered whose gimbal, plate,
   lens, star, ray, pip and actions-bar pixels match the CPU reference within stated bounds.
2. **Given** an action from the rule kernel (a turn, a zoom, a lock, an unlock, undo or redo), **When** the next
   frame is drawn, **Then** the gimbal angles, the zoom, the projected star positions, the lens verdicts, the locked
   checkpoints, the actions left and the preview of the next checkpoint show the new report, and the win or failure
   shown matches the kernel exactly.
3. **Given** a committed alignment, **When** the frame is drawn, **Then** every star is drawn at the kernel's exact
   (u, v) for its checkpoint, the lenses and constellations of a won level glow, a failed level marks the failing pair,
   and the digest is unchanged by drawing.

### User Story 2 - The picture never decides the game (Priority: P1)

Whatever the quality tier, frame rate, presentation time, camera or rendering failure, the drawn image never changes
the kernel's state or verdict; the renderer reads only the kernel's immutable snapshot, and the drawn poses, camera
coordinates, positions (u, v), residuals, errors, lens verdicts and failure are the kernel's exact values. The
renderer never re-derives the projection: it draws each star at the kernel's (u, v) as given.

**Why this priority**: the rules are exact whole numbers and reduced fractions; a picture that decided anything (for
example a star sprite whose glow touched a lens ring) would break them.

**Independent Test**: changing tier, presentation time and frame count never changes the kernel's digest; a failed
shader leaves the logical state intact and shows a fallback.

### User Story 3 - Three quality tiers (Priority: P2)

On older hardware the scene uses coarser gimbal rings and ray tubes, fewer star-volume rays and twinkles, no stardust
and no glow but keeps the same objective, stars, lenses, colours and indicators; the selected tier and its reason are
logged.

**Why this priority**: the app runs on three device classes.

**Independent Test**: tiers 0, 1 and 2 draw the gimbals, plate, lenses, stars, rays, pips and actions bars at the same
places; only the tessellation, sprite detail, stardust and glow change.

### User Story 4 - A registered candidate (Priority: P2)

The experience is part of the one app's catalog as a candidate: tests and debug builds can open it, players do not see
it as available, and the experience package, registry, catalog and content checks pass.

**Why this priority**: later features build on the candidate; players must not see it before X-R02-G25.

**Independent Test**: the package, registry and catalog checks pass; the app's unit tests open the candidate.

### Edge Cases

- **A shader that fails to compile or link:** the scene shows the documented fallback (the minimal tier, unlit), keeps
  the program name and reason, and the logical state is unchanged.
- **Zero-size or very small views, rotation and resize:** a zero-size view draws nothing and reports no error; for every
  aspect ratio from 0.4 to 2.5 the camera fits the observatory, the viewport plate, the gauges and the actions bars
  with a margin of at least 5 % on each side.
- **Stars off the plate or behind the near depth:** a required star projected outside the viewport is drawn as an
  edge marker on the plate's rim at the crossed edge (right, left, top or bottom, as the kernel names it), at the
  kernel's u or v clamped to the rim, with an outward chevron; a required star not beyond the near depth is not
  projected and is drawn as a hollow marker in a "behind" tray on the gauge plate below the instrument; a plain or
  bright star off the viewport or not beyond the near depth is not drawn; none is ever drawn at a position the kernel
  did not report.
- **Extreme levels:** 2 and 24 stars (1 and 8 designated, 0 and 4 bright), star components at ±1024, 1 and 8 lenses
  with radii 4 and 128 and centres at the viewport's limits, near 1 and 256, 1 and 7 zoom settings (1× … 4×), 1 and 3
  turnable gimbals, y at ±17 steps, 1 and 6 checkpoints of 1 and 4 pairs, budgets 1 and 24: every vertex and uniform
  stays finite and inside the fitted box.
- **Colour-blind players:** designated, bright and plain stars differ by shape (a four-ray star sprite, a larger sprite
  with a dashed halo ring, a small round point) as well as colour; a lens holding its star is a solid ring and a lens
  missing it a dashed ring; a glaring bright star carries a cross; ray tubes are solid for the next checkpoint's
  pairs; locked checkpoints are filled pips and unlocked ones hollow; the zoom is shown by a segmented dial, the
  gimbal angles by tick marks on each ring and actions by a row of bars; every star, lens, pair, measure and failure
  can be named in words by the kernel (`starDescription`, `lensDescription`, `pairDescription`, `failureDescription`,
  `progressDescription`), so no information is carried by hue only.
- **A failure (viewport depth or edge, aperture, glare, unfinished):** the failing element is marked in the broken
  colour (the star behind the near depth or past the edge, the star outside its lens with a gap line to the lens ring,
  the bright star glaring through a lens and that lens, the first checkpoint not locked); the failure shown names it,
  as the kernel's reason does.
- **A won level:** every checkpoint pip is filled, every lens of every checkpoint shows solid and, at the richer tiers,
  the constellations sparkle and the instrument radiates; the frame checks use the same positions.
- **Memory warning:** caches are released and rebuilt on the next frame.
- **Reduce Motion:** nothing moves by itself (the gimbals stand at the kernel's angle at every setting; twinkle,
  sparkle, stardust and the ray pulse are still and the constellations show crystallized at once); Reduce Flashing caps
  the glow and the constellations' brightening to the shared limit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2503-001**: The experience MUST render the observatory (three nested gimbal rings as generated meshes turned
  to the kernel's angles, with gold gear teeth and angle ticks), the viewport plate, the lens rings, the stars as
  procedural point sprites, the ray tubes, the constellation (triangulation) lines, the checkpoint pips, the zoom dial
  and the actions bars entirely from generated geometry and shader code, with no image assets.
- **FR-R02G2503-002**: Materials MUST show a deep-ink sky, parametric star volumes (pearl designated stars, gold-white
  bright stars, dim plain stars), glowing pearl triangulation rays, gold gears with a metallic highlight, lens rings
  that glow when they hold their star and projection-matched constellations that crystallize on a win, computed in
  shaders; every element also has its shape or pattern.
- **FR-R02G2503-003**: The renderer MUST read only an immutable snapshot of the kernel state; no rendering result, tier,
  time, camera or failure may change the kernel's state, digest or verdict; drawn poses, positions (u, v), residuals,
  errors, lens verdicts and failures MUST be the kernel's values, and every star MUST be drawn at the kernel's (u, v)
  as given (the kernel's viewing frame is left-handed — right, up, forward = +x, +y, +z — so the presentation maps +u
  to the plate's right and +v to its up and never re-derives or mirrors the projection itself).
- **FR-R02G2503-004**: The experience MUST offer three quality tiers that change only tessellation, sprite detail,
  stardust and glow, never the stars, lenses, colours, objective or indicators; the selected tier and the reason MUST
  be logged.
- **FR-R02G2503-005**: The experience MUST adapt the kernel to the shared experience contract (preparation from a seed,
  actions for turning each gimbal, zooming, locking, unlocking and committing, undo, redo and next level, digest,
  snapshot and restore), opening certified levels of R02-G25-02.
- **FR-R02G2503-006**: A CPU reference of the scene's projection and palette MUST exist so rendered frames can be
  checked on the simulator within stated bounds; it places every star from the kernel's report and sky (the per-pair
  camera coordinates, u and v) and never from a second projection.
- **FR-R02G2503-007**: Shader failures, resizes, memory warnings, Reduce Motion and Reduce Flashing MUST be handled as
  the edge cases state.
- **FR-R02G2503-008**: The experience MUST be registered in the catalog as a candidate and linked into the one app; the
  experience package, registry, catalog, content and dependency checks MUST pass; it MUST NOT be shown as available.
- **FR-R02G2503-009**: Existing tests MUST pass unchanged except where a test names the next unregistered candidate or
  lists the registered entries, and the kernel's source scans (feature 541's invariant test reads the files directly
  in `Core/`, feature 542's generator test the files in `Core/Content/`) stay unchanged because the presentation
  sources live in a separate `Core/Presentation/` folder outside both; every new public name is documented; the
  reference regression passes; the Cores keep running on the host.
- **FR-R02G2503-010**: No information MUST be carried by hue alone (the non-colour twins of the edge cases), and the
  presenter MUST expose its tier log, fallback reason and frame probes for diagnostics, with no telemetry leaving the
  device.
- **FR-R02G2503-011**: The experience MUST provide a scenario manifest with the standard scenarios, a full playthrough,
  a hero scenario, fixtures and the 80 acceptance scenarios of the archived matrix (R2-G25-QA-001 … 080), every
  certified action coming from a level's witness plan, so the verification runner can drive the candidate.

### Key Entities

- **Scene snapshot**: the level's stars with kinds, lenses, near depth, zoom list, turnable gimbals, checkpoints and
  pairs; the play's stage, pose (gimbal angles and zoom), locked poses, actions left and budget; from the kernel's
  report the locked checkpoints' reports (per pair the star, lens, camera coordinates, projected and inside-viewport
  flags, crossed edge and overshoot, u, v, residual, error and inside-lens verdict; glare), the preview of the next
  checkpoint, the first failure and the outcome; the camera coordinates of every star at the current pose as the
  kernel's sky gives them; level number, the crystal fraction f and presentation time.
- **Instrument geometry**: the gimbal rings with gears and ticks, the viewport plate and rim, lens rings, star sprites,
  edge markers and the behind tray, ray tubes, constellation lines, checkpoint pips, zoom dial and actions bars.
- **Quality tier**: 0, 1 or 2, with its ring and tube tessellation, star-volume detail, stardust and glow.
- **Candidate registration**: catalog entry, quality tier names, palette, capabilities, content facts, scenario manifest
  and app link.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2503-001**: On the simulator, frames of 5 certified levels (1, 21, 41, 61, 81) at each tier match the CPU
  reference: gimbal, plate, lens, star, ray, pip and actions-bar positions within the stated 6-pixel tolerance and
  palette colours within the stated luminance and channel bounds.
- **SC-R02G2503-002**: Across 200 seeded snapshots, tier changes, time steps and forced shader failures never change the
  kernel digest or verdict.
- **SC-R02G2503-003**: All generated vertex positions, normals and uniforms are finite and within stated bounds for
  every extreme setting.
- **SC-R02G2503-004**: The candidate passes the experience package, registry, catalog and content checks and opens in
  the app's unit tests; it is not listed as available.
- **SC-R02G2503-005**: Existing tests pass; the reference regression passes 7 of 7; each test finishes in under 10
  seconds; the Cores still run with `swift test` on the host.
- **SC-R02G2503-006**: The scenario manifest validates and its 80 acceptance scenarios visit 80 distinct certified
  levels; every certified action in it is accepted by the kernel and every illegal one is refused with its stated
  reason code.
- **SC-R02G2503-007** {device}: after ImplementationLock-100, the frame time at each tier on D1/D2/D3 is measured and
  recorded (no device run before then).

## Assumptions

- Gestures (drag gimbals, pinch zoom lens, tap lock orientation) are R02-G25-04; hints and progression R02-G25-05;
  accessibility and polish R02-G25-06; persistence R02-G25-07. This feature gives the experience a minimal control
  panel of labelled buttons (no segmented picker): gimbal x, y and z −/+ (only the level's turnable gimbals enabled),
  Zoom −/+, Lock, Unlock, Commit, Undo, Redo and Next level, and a text line with the kernel's progress, preview and
  failure words, so it can be exercised on the simulator.
- The visual design is the project's own archived design; all geometry and shading are original code. "Geometric
  constellations crystallizing into a radiant planetary instrument" is read as the designated stars of each
  checkpoint joined into constellation lines that turn from faint to solid, faceted light as their pairs are aligned
  and locked, and the gimbal instrument radiating on a won commit; "procedural star sprites as points, gimbal meshes
  and ray tubes" as instanced point sprites, generated torus-like ring meshes with gear teeth and swept tubes;
  "parametric star volumes, glowing triangulation rays and projection-matched constellations" as star sprites shaped
  by a parametric falloff with rays, emissive ray tubes and constellation lines drawn exactly between the kernel's
  projected positions. "Deep ink, pearl rays and gold gears" is the palette's anchor. No physical accuracy is claimed
  (no real optics, scattering or volumetrics); the shading is a mobile approximation, and the judged sky stays the
  kernel's integers.
- The window surface has no depth buffer, so the scene is drawn in painter's order with depth testing off and no face
  culling, as feature 533; the gimbal rings are drawn before (behind) the plate, outer, middle, inner.
- What is projected: for the next checkpoint (the report's `preview`) the required pairs at the current pose; for the
  locked checkpoints their pairs at their own locked poses, drawn as small ghost markers on the plate (faded, with the
  checkpoint's number as 1 … 6 dots) so a player sees what was locked; plain and bright stars at the current pose from
  the camera coordinates the kernel's sky gives for the current basis, positioned by the same exact (u, v) law; after a
  commit every locked checkpoint's pairs are drawn from the commit report. The ray tubes start at each designated star's
  fixed world direction on a sky shell around the instrument (level data, not a projection) and end at the plate point
  the kernel's (u, v) gives. The renderer converts the exact fractions to floating point only for drawing.
- The adapter (`StarlightSurveyorsExperienceCore`, experience id `r02-g25.starlight-surveyors`) prepares certified level
  (seed mod 100) + 1 from a table of certified candidate indices (each R02-G25-02 witness's `skipped`), begun with its
  tutorial dismissed so the play is `playing`; seed 0 opens level 1, as for the other round-two games. Its digest
  (domain `r02-g25.starlight-surveyors.v1`) covers the level number and the play's fingerprint only (never the record
  history, the tier or a time); snapshot schema 1 is `{level, records}` restored by replay
  (`StarlightSurveyorsPlay.replay`), refusing a damaged payload, a level outside 1 … 100 or a trace the kernel refuses.
  Refusals keep the kernel's `r02-g25.*` codes (`action`, `budget`, `stage`); the adapter adds `r02-g25.step` (a step
  of 0) and `r02-g25.not-whole`; values outside a control's declared range are refused by the engine
  (`action.out-of-range`) and a refused action changes nothing.
- Quality tiers follow feature 533's shape: `level-0` (richest) with finely tessellated rings and tubes, star volumes
  with rays and twinkle, stardust and two glow shells; `level-1` with half of each and one shell; `level-2` (the
  design's "Tier 0, D3-safe") with coarse rings and tubes, flat star sprites of the same shapes, no stardust and no
  glow. The Core's `qualityTiers` equals the presenter's levels, ordered richest first, with a `qualityProfile`; the
  exact counts and vertex limits are those of the clarifications.
- Like Crystal Quarry, the candidate's scenario manifest has the nine standard scenarios, `full-playthrough`, `hero`,
  three fixtures and the 80 acceptance scenarios; matrix row r names level (7 · (r − 1) + 82) mod 100 + 1 (083, 090,
  097, 004, …), so the 80 rows visit 80 distinct levels; its legal commands cycle `commit alignment`, `rotate
  observatory`, `align aperture`, `move sightline` and `inspect parallax`, each paired with an illegal condition
  (`viewpoint affects win`, `bright rays obscure aperture`, `gimbal lock from Euler controls`, `negative depth
  projection`, `unreachable target ray`) mapped to a kernel, adapter or engine refusal (a turn after the commit →
  `r02-g25.stage`; an unlock with nothing locked → `r02-g25.action`; `gimbal.turn [1, 18]` → `action.out-of-range`;
  `zoom.step [0]` → `r02-g25.step`; a turn with the budget spent → `r02-g25.budget`). Its registration carries the
  content facts (100 levels and the catalog digest pinned by R02-G25-02).
- Frame checks follow feature 533: offscreen renders at levels 1, 21, 41, 61 and 81 at each tier, at opening (playing)
  and after the witness plan's commit (won), sampled at points at least 6 pixels from every later-drawn element, with
  luminance and channel-difference bounds; the presenter's `probes(_:)` are the two upper backdrop corners of class
  `dark` (deep ink); the unlit fallback is checked against flat palette colours.
- `AppModelTests`' synthetic unregistered candidate moves from `r02-g25.starlight-surveyors` to the next catalog
  experience, `r03-g01.harmonic-helix`.
- New type names avoid the dependency audit's denylist (no ProjectM, MilkDrop or preset-library names).

## Traceability

| Source deliverable | Requirement |
|---|---|
| Required geometry (procedural star sprites as points, gimbal meshes and ray tubes) | FR-R02G2503-001, 002 |
| Signature shader (parametric star volumes, triangulation rays, projection-matched constellations) | FR-R02G2503-002 |
| Palette (deep ink, pearl rays and gold gears) | FR-R02G2503-002 |
| Frame architecture (snapshot → adapter → scene → GL) | FR-R02G2503-003, 005 |
| Camera decisions (explicit transform adapter between the kernel's frame and the scene's) | FR-R02G2503-003, 006 |
| Quality tiers 0/1/2, tier log | FR-R02G2503-004, 010 |
| Renderer purity; "no shader value can create a win" (acceptance matrix) | FR-R02G2503-003; SC-R02G2503-002, 003 |
| Real render captures (hero, normal play, win, failure) | FR-R02G2503-006, 011 |
| Accessibility (non-colour clues, Reduce Motion, Reduce Flashing), observability | FR-R02G2503-007, 010 |
| 80 executable acceptance scenarios (R2-G25-QA-001 … 080) | FR-R02G2503-011; SC-R02G2503-006 |
| "Register it in the catalog" (override) | FR-R02G2503-008 |
| No Stage One breakage | FR-R02G2503-009 |
| Schema migration and error handling (snapshot schema 1, restore refusals) | FR-R02G2503-005 |

## Negative Requirements / Excluded scope

- No second renderer, no image assets, no texture samplers, no network, no telemetry, no store listing, no
  advertising, no gestures beyond the minimal control panel, no second projection or optics simulation in the
  renderer, no device run before ImplementationLock-100, no availability before X-R02-G25.
