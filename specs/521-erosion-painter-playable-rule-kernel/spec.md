# Feature Specification: R02-G23-01 — Erosion Painter: playable rule kernel

**Feature Branch**: `521-erosion-painter-playable-rule-kernel` (spec directory only; work on `main`)

**Created**: 2026-11-28

**Status**: Draft

**Ledger gate**: R02-G23-01 (migration ledger, game feature of experience R02-G23) · ID namespace FR-R02G2301-###,
SC-R02G2301-###, T-R02G2301-###

**Input**: User description: the archived R02-G23-01 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Implement deterministic state transition and exact win/failure evaluation" for Erosion Painter, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/521-erosion-painter-playable-rule-kernel`; FR-R02G2301-###, SC-R02G2301-###,
  T-R02G2301-###.
- **Packaging (ADR-0009):** Erosion Painter is experience R02-G23 (`r02-g23.erosion-painter`, free) inside the single
  VisualCore app. The source's `Apps/ErosionPainter` and `Packages/GameModules/ErosionPainterCore` become the experience
  module `Packages/ExperiencesRound02/ErosionPainter`; this feature adds its pure Core with tests. Catalog registration,
  adapter and renderer come in later features of R02-G23 and its gate X-R02-G23.
- **Superseded parts of the source prompt:** the price and "no IAP" (free under the shared purchase controller); the
  Round 2 lock and per-round device campaign (ImplementationLock-100). The content count 76 (the catalog's "76
  solver-certified stages") is a milestone inside the levels of R02-G23-02: the canonical catalog is the archived
  100-level manifest (`python3 scripts/planning_index.py levels --experience R02-G23`: 20 levels in each of bands
  1 … 5, moves budgets 8 … 19, control emphases `raise terrain`, `lower terrain`, `place rain`, `dig spillway` and
  `simulate erosion`, 20 levels each). **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Exactness:** the source's law (water flux obeys local downhill differences; erosion takes min(k · flow, sediment
  capacity); deposition restores sediment; clamps conserve a material ledger) is evaluated on a square grid in integer
  arithmetic: heights, water, flow, erosion, deposition and every rule are whole numbers with fixed tie-breaks, so every
  device carves the same terrain bit for bit, and terrain plus carried sediment plus material that left the board is
  conserved exactly. The catalog's 0.016667 s timestep is the presentation clock of later features; the kernel counts
  erosion epochs and never reads a clock.
- **Shared features used:** R02-F03 (numbers) and R02-F23 (puzzle contract: the kernel's rules are a puzzle contract,
  so R02-G23-02 can certify levels).
- **Model:** feature 511 (Mycelium Architect's rule kernel) and feature 501 (Binary Gardens') for structure, stored
  form, records and refusals.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Shape the land so the rain carves the target canyon (Priority: P1) 🎯

A player sees a small desert table-land of mesas and slopes, a few protected ridges that must survive, a low basin that
must not flood, an outlet where water leaves the land, and a faint outline of the canyon the rain should carve. The
player raises and lowers ground cells, places rain clouds over chosen cells and digs a spillway through a rim, then runs
the erosion: each epoch the rain runs downhill cell to cell, the flowing water picks up ground up to what it can carry,
drops it where it slows, and leaves the land at the outlet. When the water's drainage paths and the canyon's depths
match the target within the level's tolerances, the level is won.

**Why this priority**: this is the whole game.

**Independent Test**: from a constructed level, a known arrangement wins when erosion runs; after every action the
predicted heights, flow, sediment, ledger, drainage graph and outcome equal an independent computation.

**Acceptance Scenarios**:

1. **Given** a level and its known arrangement, **When** it is set up and erosion runs, **Then** the level is won.
2. **Given** any action sequence, **When** it is applied twice, **Then** every state and the outcome are the same.
3. **Given** a cell, **When** the player inspects it, **Then** its height, its target depth, its water flow, where its
   water goes and whether it lies in a protected ridge, the flood basin or the target canyon are reported in words and
   nothing changes.

### User Story 2 - A ridge is worn away, the basin floods or the canyon misses its mark (Priority: P1)

Running erosion fails the level when a protected ridge cell is worn below its guarded height, when water collects in
the flood basin, or, once the epochs end, when the drainage graph or the canyon depths miss the target beyond the
tolerances. Each failure names its reason, the epoch, the cell and the measured value against the allowed one; the
player can undo the run and reshape.

**Independent Test**: scripted sequences end failed with the named reason on the run.

**Acceptance Scenarios**:

1. **Given** an arrangement whose rain wears a protected ridge cell below its guard, **When** erosion runs, **Then** the
   level fails `ridge` naming the epoch, the cell and its height against the guard.
2. **Given** a failed run, **When** the player undoes, **Then** play resumes with the arrangement before the run.

### User Story 3 - Undo, redo and replay (Priority: P1)

The player undoes and redoes every action exactly; a recorded trace replays to the same states everywhere.

**Independent Test**: 500 seeded traces replay identically; undo restores exact fingerprints.

### User Story 4 - The life of a level and its stored form (Priority: P2)

A level loads, may show a tutorial, plays, pauses and ends; levels have a versioned stored form that refuses damage.

**Independent Test**: the state machine refuses actions in the wrong stage; levels round-trip and damaged forms are
refused.

### Edge Cases

- **Raising a cell above the highest allowed height or lowering it below the bedrock floor:** refused without cost.
- **Raising or lowering a locked cell (the outlet, a protected ridge, a cell outside the editable area):** refused
  without cost.
- **Raising with no material left in the reserve:** refused without cost; lowering returns material to the reserve, so
  the material ledger never changes by an edit.
- **Placing rain on a cell that already has rain, beyond the level's cloud count, or clearing rain the player did not
  place:** refused without cost.
- **Flat ground or equal drops:** water follows the fixed tie-break, so flow is never ambiguous.
- **A cell lower than all its neighbours (a pit):** its water pools there; a pit inside the flood basin floods it.
- **Water carrying more ground than it can hold:** the excess is dropped where it is, so carried material never exceeds
  capacity.
- **Erosion that would cut below the bedrock floor:** clamped at the floor; the ledger stays exact.
- **A canyon depth exactly at the tolerance:** allowed; failure needs one more unit.
- **A ridge cell exactly at its guarded height:** allowed; failure needs one unit below.
- **The action budget spent:** further edits are refused; running is still allowed.
- **A level already won at load, or with nothing the player can edit or rain on:** never accepted.
- **Actions after the end:** every action is refused once the level is won or failed, except undo from failed.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2301-001**: A level MUST define a rectangular grid of cells with whole-number ground heights, the bedrock
  floor and the height ceiling, the outlet cells, the protected ridge cells with their guarded heights, the flood basin
  cells, the target canyon (the cells whose water must drain along the target drainage graph and their target depths),
  the depth and drainage tolerances, the editable cells, the material reserve, the number of rain clouds the player may
  place and their rain amount, the fixed rain, the erosion rate and the carrying capacity, the number of epochs, the
  action budget and whether it shows a tutorial. A level is refused when a value is out of range, features overlap
  where they must not, nothing can be edited or rained on, or the starting arrangement already wins.
- **FR-R02G2301-002**: The arrangement MUST consist of the player's height edits (raises and lowers per cell, with the
  reserve they take or give back) and the placed rain clouds; each edit and placement MUST respect the level's limits.
- **FR-R02G2301-003**: Water flow MUST be computed exactly every epoch: each cell's water (its rain plus the water
  flowing into it) MUST go to the neighbour of steepest downhill drop with a fixed tie-break; water at a cell with no
  lower neighbour MUST pool there; water reaching an outlet MUST leave the land.
- **FR-R02G2301-004**: Erosion and deposition MUST be computed exactly every epoch: the ground a cell's water takes
  MUST be min(rate × flow, capacity left), never below the bedrock floor; carried ground beyond capacity MUST be
  dropped; ground carried to an outlet MUST leave the land.
- **FR-R02G2301-005**: The material ledger (ground on the grid + ground carried + reserve + ground that left at the
  outlets) MUST be conserved exactly by every edit and every epoch.
- **FR-R02G2301-006**: Running erosion MUST end the level: during the epochs failed when a protected ridge cell falls
  below its guarded height (reason: ridge) or water pools in the flood basin (reason: flood), naming the epoch, the cell
  and the value; otherwise, once the epochs end, failed when the drainage graph misses the target beyond its tolerance
  (reason: drainage) or a canyon cell's depth misses its target beyond the tolerance (reason: depth), naming the first
  such cell; otherwise won.
- **FR-R02G2301-007**: An action MUST raise a cell, lower a cell, place rain, clear rain or dig a spillway, and spend
  one action; every action MUST be validated (cells, limits, change, stage, budget, previous fingerprint) and refused
  without change when invalid. Running and inspecting spend nothing.
- **FR-R02G2301-008**: Undo and redo MUST restore exact states and fingerprints; replaying a record trace MUST
  reproduce every state.
- **FR-R02G2301-009**: The level's life MUST follow a defined state machine (loading, tutorial, playing, paused, won,
  failed, result); actions while paused are refused, never partly applied.
- **FR-R02G2301-010**: Levels MUST have a versioned stored form (schema 1) with a fingerprint; damaged, edited and
  newer forms MUST be refused; a later schema MUST migrate schema 1 forward.
- **FR-R02G2301-011**: The rules MUST be expressible as a puzzle contract (R02-F23).
- **FR-R02G2301-012**: Invalid requests MUST be refused with stable reason codes `r02-g23.*`; existing modules
  unchanged.
- **FR-R02G2301-013**: The source's invariants this kernel owns (time, input budget, goal, repeatability, undo, failure
  honesty, stability, save, renderer purity) MUST each have a named direct test and a seeded neighbouring-input check.
- **FR-R02G2301-014**: Every cell, ridge, basin, outlet, cloud and measure MUST be identifiable without colour vision:
  the kernel names them in words (cells by column and row, flow directions by compass name, heights, depths, flows,
  epochs, actions left).
- **FR-R02G2301-015**: The truth metric MUST be computed exactly and reported after every action, as the kernel's
  observability: the material ledger (ground, carried, reserve, exported, total), the outlet drainage graph (where each
  cell's water goes and which outlet it reaches), the canyon depths against the target, the ridge heights against their
  guards, the water in the flood basin, the first failure and the predicted outcome.

### Key Entities

- **Level**: grid, heights, floor and ceiling, outlets, ridges with guards, flood basin, target canyon with drainage and
  depths, tolerances, editable cells, reserve, clouds, fixed rain, rate, capacity, epochs, action budget, tutorial flag,
  fingerprint.
- **Arrangement**: height edits per cell, placed rain clouds.
- **Terrain state**: heights, water, flow direction per cell, carried sediment, pooled water, exported material.
- **Erosion report**: ledger, drainage graph, canyon depths, ridge heights, basin water, first failure, outcome.
- **Action**: raise, lower, rain, clear rain, spillway, run, undo, redo.
- **Play**: stage, arrangement, actions spent, records, undo and redo stacks, failure.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2301-001**: For 500 seeded constructed levels the known arrangement wins and every refused action is
  refused with its named reason.
- **SC-R02G2301-002**: For 500 seeded action traces, replay reproduces every fingerprint and the outcome; undo of every
  action restores the exact earlier state.
- **SC-R02G2301-003**: Over 500 seeded runs, every height, flow, erosion, deposition, drainage edge and outcome equals
  an independent computation, and the material ledger total is unchanged after every edit and every epoch.
- **SC-R02G2301-004**: Failure happens on the run with the reason named, including a ridge one unit either side of its
  guard, a canyon depth one unit either side of its tolerance and a basin cell one unit either side of pooling.
- **SC-R02G2301-005**: Levels round-trip exactly; damaged, edited and newer forms are refused.
- **SC-R02G2301-006**: Existing tests pass; the reference regression passes 7 of 7; each test under 10 seconds.

## Assumptions

- "Raise and lower terrain" are the raise and lower actions, "tap cloud cells" is placing and clearing rain, "run/pause
  epochs" is the run (pause is the level's pause stage), "brush height with two-finger scale" is a presentation of
  repeated raises and lowers (R02-G23-04); the manifest's `raise terrain`, `lower terrain`, `place rain`, `dig spillway`
  (a deeper cut through a rim cell) and `simulate erosion` (the run) map to them.
- "Drainage graph and canyon height profile match target within tolerances" is the won rule; "protected ridges
  disappear or target region floods" is the ridge and flood failures; a drainage or depth miss is the honest failure
  of the won rule's two halves.
- "Mass ledger terrain + sediment and outlet graph" is the exact truth metric of FR-R02G2301-015.
- The weather, rivulet streaks and sky of the signature shader are presentation; the judged terrain is the integer
  erosion of this kernel.
- Levels and their certification (iterative heightfield transport with deterministic hydraulic approximations and seed
  replay) come in R02-G23-02; drawing in R02-G23-03; gestures in R02-G23-04.
- Erosion Painter reshapes ground by routing water downhill and moving material with it, not by growing a network
  (Mycelium Architect, R02-G22) or routing light (Binary Gardens, R02-G21); its moves and its solution representation
  are its own.
- The game design is the project's own archived design; the code is original; no third-party data is used.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Deterministic state transition (raise, lower, rain, spillway, run, budget) | FR-R02G2301-002, 007, 008, 009 |
| Water flux obeys local downhill differences | FR-R02G2301-003 |
| Erode min(k · flow, sediment capacity); deposition restores sediment | FR-R02G2301-004 |
| Clamps conserve material ledger | FR-R02G2301-005 |
| Exact win/failure evaluation (drainage and canyon profile; ridges or flood) | FR-R02G2301-006 |
| Truth metric: mass ledger and outlet graph | FR-R02G2301-015; SC-R02G2301-003 |
| Puzzle contract for certification | FR-R02G2301-011 |
| Schema migration, error handling | FR-R02G2301-010, 012 |
| Invariants INV-01 … 05 and INV-07 … 10 (INV-06 content and INV-12 novelty belong to R02-G23-02; INV-11 is superseded by the free tier) | FR-R02G2301-013 |
| Accessibility (colour independence) | FR-R02G2301-014 |
| Observability | FR-R02G2301-015 |

## Negative Requirements / Excluded scope

- No rendering, gestures, generator, solver certification, adapter, catalog registration or persistence in this
  feature; no platform floating point in the rules; no device run before ImplementationLock-100.
