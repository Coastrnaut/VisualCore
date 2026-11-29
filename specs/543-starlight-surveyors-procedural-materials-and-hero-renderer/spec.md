# Feature Specification: R02-G25-03 — Starlight Surveyors: procedural materials and hero renderer

**Feature Branch**: `543-starlight-surveyors-procedural-materials-and-hero-renderer` (spec directory only; work on
`main`)

**Created**: 2026-11-29

**Status**: Draft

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

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Watch constellations crystallize into a radiant planetary instrument (Priority: P1) 🎯

A player opens Starlight Surveyors and sees, against deep ink, a brass-gold observatory of three nested gimbal rings
(outer, middle and inner, each turned to the kernel's angle) holding a round viewport plate. On the plate the sky is
projected exactly as the kernel projects it at the current pose: designated stars as pearl star sprites with rays,
bright stars as larger gold-white sprites with a warning halo, plain stars as small dim points, and the level's lenses
as rings on the plate. Pearl ray tubes run from each designated star of the next checkpoint to the place where it lands
on the plate, and faint triangulation lines join the designated stars of that checkpoint into a constellation. As the
gimbals turn and the zoom changes, the stars slide across the plate; a star inside its lens makes the lens ring glow,
and locked checkpoints are shown as filled pips. When the commit wins, every checkpoint's constellation crystallizes:
its lines become solid, its lenses blaze and the instrument radiates, while the zoom, the checkpoints locked and the
actions left are shown beside the plate.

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
- **Stars off the plate or behind the near depth:** a star projected outside the viewport is drawn as an edge marker on
  the plate's rim at the crossed edge (right, left, top or bottom, as the kernel names it) with an outward chevron; a
  star not beyond the near depth is not projected and is drawn as a hollow marker in a "behind" tray beside the plate;
  neither is ever drawn at a position the kernel did not report.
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
- **Reduce Motion:** nothing moves by itself (gimbals snap to the kernel's angle without easing; twinkle and stardust
  are still); Reduce Flashing caps the glow and the constellations' brightening to the shared limit.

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
  kernel's sky gives them; level number and presentation time.
- **Instrument geometry**: the gimbal rings with gears and ticks, the viewport plate and rim, lens rings, star sprites,
  edge markers and the behind tray, ray tubes, constellation lines, checkpoint pips, zoom dial and actions bars.
- **Quality tier**: 0, 1 or 2, with its ring and tube tessellation, star-volume detail, stardust and glow.
- **Candidate registration**: catalog entry, quality tier names, palette, capabilities, content facts, scenario manifest
  and app link.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2503-001**: On the simulator, frames of 5 certified levels (1, 21, 41, 61, 81) at each tier match the CPU
  reference: gimbal, plate, lens, star, ray, pip and actions-bar positions within the stated tolerance and palette
  colours within the stated distance.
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
  culling, as feature 533; the gimbal rings are ordered back to front from the authored camera.
- What is projected: for the next checkpoint (the report's `preview`) the required pairs at the current pose; for the
  locked checkpoints their pairs at their own locked poses, drawn as small ghost markers on the plate (faded, with the
  checkpoint's number) so a player sees what was locked; plain and bright stars at the current pose from the camera
  coordinates the kernel's sky gives for the current basis, positioned by the same exact (u, v) law; after a commit
  every locked checkpoint's pairs are drawn from the commit report. The ray tubes start at each designated star's
  fixed world direction on a sky shell around the instrument (level data, not a projection) and end at the plate point
  the kernel's (u, v) gives. The renderer converts the exact fractions to floating point only for drawing.
- The adapter (`StarlightSurveyorsExperienceCore`, experience id `r02-g25.starlight-surveyors`) prepares certified level
  (seed mod 100) + 1 from a table of certified candidate indices (each R02-G25-02 witness's `skipped`), begun with its
  tutorial dismissed so the play is `playing`; seed 0 opens level 1, as for the other round-two games. Its digest
  (domain `r02-g25.starlight-surveyors.v1`) covers the level number and the play's fingerprint only (never the record
  history, the tier or a time); snapshot schema 1 is `{level, records}` restored by replay
  (`StarlightSurveyorsPlay.replay`), refusing a damaged payload, a level outside 1 … 100 or a trace the kernel refuses.
  Refusals keep the kernel's `r02-g25.*` codes (`action`, `budget`, `stage`); values outside a control's declared range
  are refused by the engine (`action.out-of-range`) and a refused action changes nothing.
- Quality tiers follow feature 533's shape: `level-0` (richest) with finely tessellated rings and tubes, star volumes
  with rays and twinkle, stardust and two glow shells; `level-1` with half of each and one shell; `level-2` (the
  design's "Tier 0, D3-safe") with coarse rings and tubes, plain point sprites, no stardust and no glow. The Core's
  `qualityTiers` equals the presenter's levels, ordered richest first, with a `qualityProfile`; exact counts and
  vertex limits are settled in clarify.
- Like Crystal Quarry, the candidate's scenario manifest has the nine standard scenarios, `full-playthrough`, `hero`,
  three fixtures and the 80 acceptance scenarios; matrix row r names level (7 · (r − 1) + 82) mod 100 + 1 (083, 090,
  097, 004, …), so the 80 rows visit 80 distinct levels; its legal commands cycle `commit alignment`, `rotate
  observatory`, `align aperture`, `move sightline` and `inspect parallax`, each paired with an illegal condition
  (`viewpoint affects win`, `bright rays obscure aperture`, `gimbal lock from Euler controls`, `negative depth
  projection`, `unreachable target ray`) mapped to a kernel or engine refusal (for example an action after the commit
  → `r02-g25.stage`, a turn of y beyond ±17 steps → `r02-g25.action`); the exact mapping is settled in clarify. Its
  registration carries the content facts (100 levels and the catalog digest pinned by R02-G25-02).
- Frame checks follow feature 533: offscreen renders at levels 1, 21, 41, 61 and 81 at each tier, at opening (playing)
  and after the witness plan's commit (won), sampled at points away from later-drawn elements, with luminance and
  channel-difference bounds; the presenter's `probes(_:)` are two backdrop corners of class `dark` (deep ink); the
  unlit fallback is checked against flat palette colours.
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
