# Feature Specification: R02-G23-03 — Erosion Painter: procedural materials and hero renderer

**Feature Branch**: `523-erosion-painter-procedural-materials-and-hero-renderer` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Draft

**Ledger gate**: R02-G23-03 (migration ledger, game feature of experience R02-G23) · ID namespace FR-R02G2303-###,
SC-R02G2303-###, T-R02G2303-###

**Input**: User description: the archived R02-G23-03 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Render signature geometry and materials entirely in shaders and generated meshes" for Erosion Painter (code-only
hero: "mesas dissolving into shining rivulets under spectacular algorithmic weather"), with the canonical overrides of
ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/523-erosion-painter-procedural-materials-and-hero-renderer`; FR-R02G2303-###,
  SC-R02G2303-###, T-R02G2303-###.
- **Packaging (ADR-0009):** the source's `Apps/ErosionPainter` becomes the experience target
  `ErosionPainterExperience` (with its tests) in `Packages/ExperiencesRound02/ErosionPainter/Experience` beside the
  existing `ErosionPainterCore`; the experience `r02-g23.erosion-painter` (free) is registered in the catalog as a
  candidate (not available) and linked into the one app, as Mycelium Architect was at R02-G22-03; it becomes available
  only at its gate X-R02-G23.
- **Superseded parts of the source prompt:** price and "no IAP" (free under the shared purchase controller); the Round 2
  lock and per-round device campaign (ImplementationLock-100); "content count 76" (the catalog's "76 solver-certified
  stages") is a milestone figure — the catalog is the 100 certified levels of R02-G23-02. **Device-only items:**
  frame-time and thermal budgets on D1/D2/D3, recorded as `{device}` tasks for after ImplementationLock-100.
  **Owner-only items:** none.
- **Shared features used:** R02-F05 (generated meshes), R02-F07 (emissive and glow passes), R02-F10 (quality tiers and
  non-colour clues) and the shared custom-shader mesh renderer added at R02-G01-03, through the existing VisualCore
  packages; the kernel of R02-G23-01 (grid of heights, outlets, protected ridges with guards, flood basin, target
  canyon with drains and target heights, editable cells, clouds, epochs, the erosion report and the material ledger)
  and the rain sites and 100 certified levels of R02-G23-02 (pinned catalog digest
  4237a40d4bf37d5afd9d7508ffc636bd6cc40b8bf237fa70fee0a4cb5b0aae83); this gate starts after R02-G23-02 is recorded.
- **Model:** feature 513 (Mycelium Architect's hero renderer and experience), itself modelled on feature 503.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Watch rain carve shining rivulets through sunset mesas (Priority: P1) 🎯

A player opens Erosion Painter and sees a small table-land from above at a slight angle: a terrain heightfield in mesa
strata, banded in sunset vermilion and darkening into violet shadow on its lower slopes, under a dusk sky of drifting
algorithmic weather. Protected ridges stand as crested markers, the flood basin lies as a hatched hollow, the outlets
glow as notches in the grid's edge, and a faint outline traces the ghost profile of the canyon the rain should carve.
Rain clouds hang as soft volumes above their cells with falling streaks. When the erosion runs, turquoise water
streaks flow along each cell's drain, brighter where more water flows; the ground sinks where it was cut and takes a
sediment tint where ground was deposited, epoch by epoch, as the mesas dissolve into rivulets. Beside the terrain,
gauges show the material ledger (ground, reserve, exported), the canyon cells on target, the ridges held, the basin's
dryness and the actions left.

**Why this priority**: the hero scene is the game's identity and the first thing a player sees.

**Independent Test**: on the simulator the experience opens a certified level and renders a frame whose terrain,
water streaks, ridges, basin, canyon outline, outlets, clouds, gauges and actions bars are where a CPU reference of
the same snapshot says they are, in the stated colours.

**Acceptance Scenarios**:

1. **Given** a certified level, **When** the experience opens it, **Then** a frame is rendered whose terrain, ridge,
   basin, outlet, cloud, water-streak, gauge and actions-bar pixels match the CPU reference within stated bounds.
2. **Given** an action from the rule kernel, **When** the next frame is drawn, **Then** the edited heights, clouds,
   the predicted run's terrain, drains and flow and the gauges show the new report, and the win or failure shown
   matches the kernel exactly.
3. **Given** a shown epoch, **When** it changes, **Then** exactly the heights, drains, flow and deposits of that epoch
   of the kernel's report are drawn, while the digest is unchanged.

### User Story 2 - The picture never decides the game (Priority: P1)

Whatever the quality tier, frame rate, presentation time, shown epoch, weather or rendering failure, the drawn image
never changes the kernel's state or verdict; the renderer reads only the kernel's immutable snapshot, and the drawn
heights, drains, flows, deposits, ledger and canyon states are the kernel's exact integers.

**Why this priority**: the rules are exact integers; a picture that decided anything would break them.

**Independent Test**: changing tier, presentation time, shown epoch and frame count never changes the kernel's
digest; a failed shader leaves the logical state intact and shows a fallback.

### User Story 3 - Three quality tiers (Priority: P2)

On older hardware the scene uses a coarser terrain tessellation, fewer water streaks, no weather particles and no glow
but keeps the same objective, heights, drains, colours and indicators; the selected tier and its reason are logged.

**Why this priority**: the app runs on three device classes.

**Independent Test**: tiers 0, 1 and 2 draw the cells, ridges, basin, outlets, canyon outline, clouds, gauges and
actions bars at the same places; only the tessellation, streak density, weather particles and glow change.

### User Story 4 - A registered candidate (Priority: P2)

The experience is part of the one app's catalog as a candidate: tests and debug builds can open it, players do not see
it as available, and the experience package, registry, catalog and content checks pass.

**Why this priority**: later features build on the candidate; players must not see it before X-R02-G23.

**Independent Test**: the package, registry and catalog checks pass; the app's unit tests open the candidate.

### Edge Cases

- **A shader that fails to compile or link:** the scene shows the documented fallback (the minimal tier, unlit), keeps
  the program name and reason, and the logical state is unchanged.
- **Zero-size or very small views, rotation and resize:** a zero-size view draws nothing and reports no error; for every
  aspect ratio from 0.4 to 2.5 the camera fits the terrain at its highest possible height, the clouds above it, the
  gauges and the actions bars with a margin of at least 5 % on each side.
- **Extreme levels:** grids of 4 × 4 and 16 × 16, heights 0 and 60 (deposits above the ceiling included), epochs 1 and
  32, 1 and 32 canyon cells, flows 0 and up to 112, 1 and 3 outlets, 0 and 14 clouds, reserves 0 and 64, budgets 1 and
  24: every vertex and uniform stays finite and inside the fitted box.
- **Colour-blind players:** ridges, basin, outlets, clouds and canyon differ by shape (a crested ridge marker, a
  hatched hollow, a notch in the edge, a puffed cloud volume, a dashed canyon outline) as well as colour; a canyon cell
  on target is filled and a missed one hollow; water streaks carry flow by width and streak count as well as
  brightness; gauges carry the ledger by segment length with labelled ticks, ridges held and canyon cells on target by
  filled or hollow pips, basin dryness by a filled or hollow drop, actions by a row of bars; every cell, drain, epoch,
  measure and failure can be named in words by the kernel, so no information is carried by hue only.
- **A failure (flood, ridge, drainage, depth):** the failing element is marked in the broken colour (the flooded basin
  pit, the worn ridge cell below its guard, the canyon cell whose drain mismatches its target, the canyon cell whose
  depth misses its target beyond the tolerance); the shown epoch is the failing epoch for flood and ridge; the failure
  shown names it, as the kernel's reason does.
- **A won level:** every canyon cell shows filled, the streaks run to the outlet and, at the richer tiers, the outlet
  and canyon glow; the frame checks use the same positions.
- **Memory warning:** caches are released and rebuilt on the next frame.
- **Reduce Motion:** nothing moves by itself (the shown epoch never advances by time; water streaks, falling rain and
  weather are still); Reduce Flashing caps the glow and any lightning-like weather brightening to the shared limit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2303-001**: The experience MUST render the terrain heightfield (an adaptive tessellated mesh in mesa strata
  colours), the water streaks along each cell's drain, the sediment tint, the protected ridges, the flood basin, the
  target canyon's outline and ghost profile, the outlets, the rain clouds with falling streaks, the raster-free
  procedural sky, the gauges and the actions bars entirely from generated geometry and shader code, with no image
  assets.
- **FR-R02G2303-002**: Materials MUST show vermilion strata bands with violet shadow, turquoise water streaks whose
  brightness follows the flow, a sediment tint where ground was deposited, glowing outlet notches, soft cloud volumes
  and a dusk sky with algorithmic weather, computed in shaders; every element also has its shape or pattern.
- **FR-R02G2303-003**: The renderer MUST read only an immutable snapshot of the kernel state; no rendering result, tier,
  time, shown epoch, weather or failure may change the kernel's state, digest or verdict; drawn heights, drains, flows,
  deposits, ledger, ridge, basin and canyon states MUST be the kernel's values at the shown epoch.
- **FR-R02G2303-004**: The experience MUST offer three quality tiers that change only tessellation, streak density,
  weather particles and glow, never the heights, drains, colours, objective or indicators; the selected tier and the
  reason MUST be logged.
- **FR-R02G2303-005**: The experience MUST adapt the kernel to the shared experience contract (preparation from a seed,
  actions for raise, lower, spillway, rain and clear rain on a cell, running the epochs, undo, redo, next level and the
  shown epoch, digest, snapshot and restore), opening certified levels of R02-G23-02.
- **FR-R02G2303-006**: A CPU reference of the scene's projection and palette MUST exist so rendered frames can be
  checked on the simulator within stated bounds.
- **FR-R02G2303-007**: Shader failures, resizes, memory warnings, Reduce Motion and Reduce Flashing MUST be handled as
  the edge cases state.
- **FR-R02G2303-008**: The experience MUST be registered in the catalog as a candidate and linked into the one app; the
  experience package, registry, catalog, content and dependency checks MUST pass; it MUST NOT be shown as available.
- **FR-R02G2303-009**: Existing tests MUST pass unchanged except where a test names the next unregistered candidate or
  lists the registered entries, and the kernel's source scans (feature 521's invariant tests read the files directly in
  `Core/`, feature 522's generator test the files in `Core/Content/`) stay unchanged because the presentation sources
  live in a separate `Core/Presentation/` folder outside both; every new public name is documented; the reference
  regression passes; the Cores keep running on the host.
- **FR-R02G2303-010**: No information MUST be carried by hue alone (the non-colour twins of the edge cases), and the
  presenter MUST expose its tier log, fallback reason and frame probes for diagnostics, with no telemetry leaving the
  device.

### Key Entities

- **Scene snapshot**: the level's grid, start heights, floor and ceiling, outlets, ridges with guards, basin cells,
  canyon cells with target drains and heights, editable cells, rain sites and fixed rain; the arrangement (edits and
  placed clouds); from the kernel's report the per-epoch heights, drains, flow, eroded, deposited and exported
  material, the ledger, the canyon, ridge and basin states, the first failure and the outcome; the shown epoch, fit
  scale, stage, actions left, budget, level number and presentation time.
- **Terrain geometry**: the heightfield mesh and strata, the water streaks, sediment tint, ridge markers, basin
  hatching, canyon outline and ghost profile, outlet notches, cloud volumes and rain streaks, the sky, the gauges and
  the actions bars.
- **Quality tier**: 0, 1 or 2, with its tessellation, streak density, weather particles and glow.
- **Candidate registration**: catalog entry, quality tier names, palette, capabilities, content facts, scenario manifest
  and app link.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2303-001**: On the simulator, frames of 5 certified levels (1, 21, 41, 61, 81) at each tier match the CPU
  reference: terrain, ridge, basin, outlet, cloud, streak, gauge and actions-bar positions within the stated tolerance
  and palette colours within the stated distance.
- **SC-R02G2303-002**: Across 200 seeded snapshots, tier changes, time steps, shown-epoch changes and forced shader
  failures never change the kernel digest or verdict.
- **SC-R02G2303-003**: All generated vertex positions, normals and uniforms are finite and within stated bounds for
  every extreme setting.
- **SC-R02G2303-004**: The candidate passes the experience package, registry, catalog and content checks and opens in
  the app's unit tests; it is not listed as available.
- **SC-R02G2303-005**: Existing tests pass; the reference regression passes 7 of 7; each test finishes in under 10
  seconds; the Cores still run with `swift test` on the host.
- **SC-R02G2303-006** {device}: after ImplementationLock-100, the frame time at each tier on D1/D2/D3 is measured and
  recorded (no device run before then).

## Assumptions

- Gestures (brush height with two-finger scale, tap cloud cells, run/pause epochs) are R02-G23-04; hints and
  progression R02-G23-05; accessibility and polish R02-G23-06; persistence R02-G23-07. This feature gives the
  experience a minimal control panel (a cell cursor with column and row −/+, raise, lower, spillway, rain, clear rain,
  epoch −/+, run, undo, redo, next level, each labelled) so it can be exercised on the simulator.
- The visual design is the project's own archived design; all geometry and shading are original code. "Mesas
  dissolving into shining rivulets under spectacular algorithmic weather" is read as a banded vermilion table-land whose
  heights fall epoch by epoch as turquoise streaks run along the kernel's drains, under a procedural dusk sky with
  drifting weather; "adaptive tessellated heightfield and flowing shader streaks" as the terrain mesh (subdivided more
  at the richer tiers, its heights always the kernel's per-cell integers) and the water streaks moving along each
  drain; "procedural heightfields channel glowing water and sediment; deterministic heightfields, erosion
  approximation, instanced scenery and raster-free sky" as the heights, streaks and sediment tint drawn from the
  kernel's report, instanced ridge markers, outlet notches and clouds, and a sky computed per fragment without any
  texture (the judged erosion stays the kernel's integer rules). No physical accuracy is claimed; the shading is a
  mobile approximation.
- The shown epoch is presentation state of the adapter (never in the digest), equal to the epochs run (or the failing
  epoch) at opening and after every action, undo, redo, next level, reset and restore, and never advanced by time; it
  replaces feature 513's shown pulse.
- Like Mycelium Architect, the candidate's scenario manifest has the standard scenarios, `full-playthrough`, `hero`,
  fixtures and the 80 acceptance scenarios of the archived matrix (R2-G23-QA-001 … 080), and its registration carries
  the content facts (100 levels and the pinned catalog digest of R02-G23-02).
- `AppModelTests`' synthetic unregistered candidate moves to the next round-two game, `r02-g24.crystal-quarry`.
- New type names avoid the dependency audit's denylist (no ProjectM, MilkDrop or preset-library names).

## Traceability

| Source deliverable | Requirement |
|---|---|
| Required geometry (adaptive tessellated heightfield and flowing shader streaks) | FR-R02G2303-001, 002 |
| Signature shader (glowing water and sediment, instanced scenery, raster-free sky) and palette | FR-R02G2303-002 |
| Frame architecture (snapshot → adapter → scene → GL) | FR-R02G2303-003, 005 |
| Quality tiers 0/1/2, tier log | FR-R02G2303-004, 010 |
| Renderer purity, stability (INV-08, INV-10; CPU-GPU discrepancy) | FR-R02G2303-003; SC-R02G2303-002, 003 |
| Real render captures | FR-R02G2303-006 |
| Accessibility (non-colour clues, Reduce Motion, Reduce Flashing), observability | FR-R02G2303-007, 010 |
| "Register it in the catalog" (override) | FR-R02G2303-008 |
| No Stage One breakage | FR-R02G2303-009 |

## Negative Requirements / Excluded scope

- No second renderer, no image assets, no texture samplers, no network, no telemetry, no store listing, no
  advertising, no gestures beyond the minimal control panel, no physical erosion simulation in the renderer, no device
  run before ImplementationLock-100, no availability before X-R02-G23.
