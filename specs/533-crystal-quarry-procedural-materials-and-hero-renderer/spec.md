# Feature Specification: R02-G24-03 — Crystal Quarry: procedural materials and hero renderer

**Feature Branch**: `533-crystal-quarry-procedural-materials-and-hero-renderer` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Draft

**Ledger gate**: R02-G24-03 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2403-###,
SC-R02G2403-###, T-R02G2403-###

**Input**: User description: the archived R02-G24-03 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Render signature geometry and materials entirely in shaders and generated meshes" for Crystal Quarry (code-only hero:
"black slate parting to show incandescent crystalline constellations"), with the canonical overrides of ADR-0009 and
Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/533-crystal-quarry-procedural-materials-and-hero-renderer`; FR-R02G2403-###,
  SC-R02G2403-###, T-R02G2403-###.
- **Packaging (ADR-0009):** the source's `Apps/CrystalQuarry` becomes the experience target `CrystalQuarryExperience`
  (with its tests) in `Packages/ExperiencesRound02/CrystalQuarry/Experience` beside the existing `CrystalQuarryCore`;
  the experience `r02-g24.crystal-quarry` (free) is registered in the catalog as a candidate (not available) and linked
  into the one app, as Erosion Painter was at R02-G23-03; it becomes available only at its gate X-R02-G24.
- **Superseded parts of the source prompt:** price and "no IAP" (free under the shared purchase controller); the Round 2
  lock and per-round device campaign (ImplementationLock-100); "content count 86" (the catalog's "86 solver-certified
  stages") is a milestone figure — the catalog is the 100 certified levels of R02-G24-02. **Device-only items:**
  frame-time and thermal budgets on D1/D2/D3, recorded as `{device}` tasks for after ImplementationLock-100.
  **Owner-only items:** none.
- **Shared features used:** R02-F05 (generated meshes), R02-F07 (emissive and glow passes), R02-F10 (quality tiers and
  non-colour clues), R02-F11 and R02-F12 (constructive and convex geometry) and the shared custom-shader mesh renderer
  added at R02-G01-03, through the existing VisualCore packages; the kernel of R02-G24-01 (lattice of cells, Voronoi
  chunks with bedrock, cleavage planes, splits with cut costs, pieces, gem nodes with targets and critical parts, seams,
  exposure, support, the energy and the commit report) and the 100 certified levels of R02-G24-02 (with their pinned
  catalog digest); this gate starts after R02-G24-02 is recorded.
- **Model:** feature 523 (Erosion Painter's hero renderer and experience), itself modelled on features 513 and 503.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Watch black slate part to reveal glowing crystal constellations (Priority: P1) 🎯

A player opens Crystal Quarry and sees a slab of black slate from slightly above, its cross-section extruded into a
block of convex chunks with fine edges, resting on a darker quarry floor. Through the stone, faint glowing seams join
gem nodes into a constellation: target gems in emerald, critical gems ringed in molten rose, plain gems dimmer. The
cleavage planes show as thin guide lines across the slab, the selected one brighter; planned splits show as glowing
fracture lines through their pieces, and pieces marked for lifting hover slightly with an outline. When the plan is
committed, the slate parts along the planned fractures, the lifted pieces rise away and the exposed gems blaze into an
incandescent constellation, while an energy gauge, the targets exposed, the supported pieces and the actions left are
shown beside the slab.

**Why this priority**: the hero scene is the game's identity and the first thing a player sees.

**Independent Test**: on the simulator the experience opens a certified level and renders a frame whose chunks,
fractures, gems, seams, planes, lifted pieces, gauges and actions bars are where a CPU reference of the same snapshot
says they are, in the stated colours.

**Acceptance Scenarios**:

1. **Given** a certified level, **When** the experience opens it, **Then** a frame is rendered whose chunk, plane,
   fracture, gem, seam, gauge and actions-bar pixels match the CPU reference within stated bounds.
2. **Given** an action from the rule kernel, **When** the next frame is drawn, **Then** the selected plane, the planned
   splits and lifts, the predicted pieces, exposure and support, and the gauges show the new report, and the win or
   failure shown matches the kernel exactly.
3. **Given** a committed plan, **When** the frame is drawn, **Then** the pieces are drawn exactly as the kernel's report
   divides them, the lifted pieces are drawn away from the slab, and the exposed gems glow, while the digest is
   unchanged by drawing.

### User Story 2 - The picture never decides the game (Priority: P1)

Whatever the quality tier, frame rate, presentation time, camera or rendering failure, the drawn image never changes
the kernel's state or verdict; the renderer reads only the kernel's immutable snapshot, and the drawn pieces, costs,
exposure, support and energy are the kernel's exact values.

**Why this priority**: the rules are exact integers on a lattice; a picture that decided anything would break them.

**Independent Test**: changing tier, presentation time and frame count never changes the kernel's digest; a failed
shader leaves the logical state intact and shows a fallback.

### User Story 3 - Three quality tiers (Priority: P2)

On older hardware the scene uses fewer chunk bevels, fewer sparkle points, no dust and no glow but keeps the same
objective, pieces, gems, colours and indicators; the selected tier and its reason are logged.

**Why this priority**: the app runs on three device classes.

**Independent Test**: tiers 0, 1 and 2 draw the chunks, planes, fractures, gems, seams, gauges and actions bars at the
same places; only the bevels, sparkle, dust and glow change.

### User Story 4 - A registered candidate (Priority: P2)

The experience is part of the one app's catalog as a candidate: tests and debug builds can open it, players do not see
it as available, and the experience package, registry, catalog and content checks pass.

**Why this priority**: later features build on the candidate; players must not see it before X-R02-G24.

**Independent Test**: the package, registry and catalog checks pass; the app's unit tests open the candidate.

### Edge Cases

- **A shader that fails to compile or link:** the scene shows the documented fallback (the minimal tier, unlit), keeps
  the program name and reason, and the logical state is unchanged.
- **Zero-size or very small views, rotation and resize:** a zero-size view draws nothing and reports no error; for every
  aspect ratio from 0.4 to 2.5 the camera fits the slab, the lifted pieces at their highest, the gauges and the actions
  bars with a margin of at least 5 % on each side.
- **Extreme levels:** lattices of 4 × 4 and 12 × 10, 3 and 12 seeds, 2 and 16 planes of every direction, 2 and 16 gem
  nodes, 1 and 24 seams, energy 1 and 99, budgets 1 and 24, plans of 0 and 24 steps: every vertex and uniform stays
  finite and inside the fitted box.
- **Colour-blind players:** targets, critical gems, plain gems, planes, fractures and lifted pieces differ by shape (a
  star-cut target gem, a ringed critical gem, a small round plain gem, a thin dashed plane line, a jagged fracture line,
  a raised outlined piece) as well as colour; an exposed target is filled and a buried one hollow; seams carry exposure
  by a solid or dotted line; gauges carry the energy by segment length with labelled ticks, targets exposed and pieces
  supported by filled or hollow pips, actions by a row of bars; every cell, piece, plane, gem, seam, measure and failure
  can be named in words by the kernel, so no information is carried by hue only.
- **A failure (energy, gem, collapse, buried):** the failing element is marked in the broken colour (the split that ran
  past the energy, the critical seam cut or the critical gem carried away, the unsupported piece, the buried target);
  the failure shown names it, as the kernel's reason does.
- **A won level:** every target shows filled, the exposed seams glow and, at the richer tiers, the constellation
  sparkles; the frame checks use the same positions.
- **Memory warning:** caches are released and rebuilt on the next frame.
- **Reduce Motion:** nothing moves by itself (lifted pieces are drawn at their raised place without a rising animation;
  sparkle and dust are still); Reduce Flashing caps the glow and the gems' brightening to the shared limit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2403-001**: The experience MUST render the slate slab (the lattice cross-section extruded into a block of
  generated convex chunk meshes with bevelled edges), the quarry floor, the cleavage planes, the planned fractures, the
  lifted pieces, the gem nodes, the seams, the gauges and the actions bars entirely from generated geometry and shader
  code, with no image assets.
- **FR-R02G2403-002**: Materials MUST show black slate with obsidian sheen, emerald target gems, molten-rose critical
  gems, glowing mineral seams that emerge through the fractures, a bright selected plane and an incandescent exposed
  constellation, computed in shaders; every element also has its shape or pattern.
- **FR-R02G2403-003**: The renderer MUST read only an immutable snapshot of the kernel state; no rendering result, tier,
  time, camera or failure may change the kernel's state, digest or verdict; drawn pieces, costs, exposure, support and
  energy MUST be the kernel's values.
- **FR-R02G2403-004**: The experience MUST offer three quality tiers that change only bevels, sparkle, dust and glow,
  never the pieces, gems, colours, objective or indicators; the selected tier and the reason MUST be logged.
- **FR-R02G2403-005**: The experience MUST adapt the kernel to the shared experience contract (preparation from a seed,
  actions for select, rotate, split, unsplit, lift, unlift and commit, undo, redo and next level, digest, snapshot and
  restore), opening certified levels of R02-G24-02.
- **FR-R02G2403-006**: A CPU reference of the scene's projection and palette MUST exist so rendered frames can be
  checked on the simulator within stated bounds.
- **FR-R02G2403-007**: Shader failures, resizes, memory warnings, Reduce Motion and Reduce Flashing MUST be handled as
  the edge cases state.
- **FR-R02G2403-008**: The experience MUST be registered in the catalog as a candidate and linked into the one app; the
  experience package, registry, catalog, content and dependency checks MUST pass; it MUST NOT be shown as available.
- **FR-R02G2403-009**: Existing tests MUST pass unchanged except where a test names the next unregistered candidate or
  lists the registered entries, and the kernel's source scans (feature 531's invariant tests read the files directly in
  `Core/`, feature 532's generator test the files in `Core/Content/`) stay unchanged because the presentation sources
  live in a separate `Core/Presentation/` folder outside both; every new public name is documented; the reference
  regression passes; the Cores keep running on the host.
- **FR-R02G2403-010**: No information MUST be carried by hue alone (the non-colour twins of the edge cases), and the
  presenter MUST expose its tier log, fallback reason and frame probes for diagnostics, with no telemetry leaving the
  device.

### Key Entities

- **Scene snapshot**: the level's lattice, seeds and chunks, bedrock, planes, gem nodes with kinds, seams; the play's
  selected plane and plan (splits and lifts); from the kernel's report the pieces, costs, energy spent and left, lifted
  and supported pieces, the support graph, exposed nodes and seams, the first failure and the outcome; fit scale, stage,
  actions left, budget, level number and presentation time.
- **Slab geometry**: the chunk meshes and edges, the floor, the plane lines, fracture lines, lifted pieces, gems, seams,
  gauges and actions bars.
- **Quality tier**: 0, 1 or 2, with its bevels, sparkle, dust and glow.
- **Candidate registration**: catalog entry, quality tier names, palette, capabilities, content facts, scenario manifest
  and app link.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2403-001**: On the simulator, frames of 5 certified levels (1, 21, 41, 61, 81) at each tier match the CPU
  reference: chunk, plane, fracture, gem, seam, gauge and actions-bar positions within the stated tolerance and palette
  colours within the stated distance.
- **SC-R02G2403-002**: Across 200 seeded snapshots, tier changes, time steps and forced shader failures never change the
  kernel digest or verdict.
- **SC-R02G2403-003**: All generated vertex positions, normals and uniforms are finite and within stated bounds for
  every extreme setting.
- **SC-R02G2403-004**: The candidate passes the experience package, registry, catalog and content checks and opens in
  the app's unit tests; it is not listed as available.
- **SC-R02G2403-005**: Existing tests pass; the reference regression passes 7 of 7; each test finishes in under 10
  seconds; the Cores still run with `swift test` on the host.
- **SC-R02G2403-006** {device}: after ImplementationLock-100, the frame time at each tier on D1/D2/D3 is measured and
  recorded (no device run before then).

## Assumptions

- Gestures (drag guided cleavage stroke, tap inspect mineral glow, rotate core) are R02-G24-04; hints and progression
  R02-G24-05; accessibility and polish R02-G24-06; persistence R02-G24-07. This feature gives the experience a minimal
  control panel (a cell cursor with column and row −/+, select plane −/+, rotate, split, unsplit, lift, unlift, commit,
  undo, redo, next level, each labelled) so it can be exercised on the simulator.
- The visual design is the project's own archived design; all geometry and shading are original code. "Black slate
  parting to show incandescent crystalline constellations" is read as the slab's chunks separating along the kernel's
  fractures and the lifted pieces rising away so the exposed gems and seams blaze; "deterministic Voronoi chunk meshes
  with internal seam shader" as each piece drawn as the extruded union of its lattice cells with bevelled edges and the
  seams shaded inside the stone, brighter where exposed; "glowing mineral seams emerge through geometric stone
  fractures" as the seam glow strongest along fracture lines and exposed faces. No physical accuracy is claimed; the
  shading is a mobile approximation, and the judged rock stays the kernel's lattice.
- The committed state is drawn from the kernel's report (lifted pieces displaced by a fixed lift height); before a
  commit, the predicted report of the plan is drawn faintly (ghost fractures and ghost lifts), as feature 523 drew the
  predicted run.
- Like Erosion Painter, the candidate's scenario manifest has the standard scenarios, `full-playthrough`, `hero`,
  fixtures and the 80 acceptance scenarios of the archived matrix (R2-G24-QA-001 … 080), and its registration carries
  the content facts (100 levels and the pinned catalog digest of R02-G24-02).
- `AppModelTests`' synthetic unregistered candidate moves to the next round-two game, `r02-g25.starlight-surveyors`.
- New type names avoid the dependency audit's denylist (no ProjectM, MilkDrop or preset-library names).

## Traceability

| Source deliverable | Requirement |
|---|---|
| Required geometry (deterministic Voronoi chunk meshes with internal seam shader) | FR-R02G2403-001, 002 |
| Signature shader (glowing mineral seams through stone fractures) and palette (slate obsidian, emerald, molten rose) | FR-R02G2403-002 |
| Frame architecture (snapshot → adapter → scene → GL) | FR-R02G2403-003, 005 |
| Quality tiers 0/1/2, tier log | FR-R02G2403-004, 010 |
| Renderer purity, stability (INV-08, INV-10) | FR-R02G2403-003; SC-R02G2403-002, 003 |
| Real render captures | FR-R02G2403-006 |
| Accessibility (non-colour clues, Reduce Motion, Reduce Flashing), observability | FR-R02G2403-007, 010 |
| "Register it in the catalog" (override) | FR-R02G2403-008 |
| No Stage One breakage | FR-R02G2403-009 |

## Negative Requirements / Excluded scope

- No second renderer, no image assets, no texture samplers, no network, no telemetry, no store listing, no
  advertising, no gestures beyond the minimal control panel, no physical fracture simulation in the renderer, no device
  run before ImplementationLock-100, no availability before X-R02-G24.
