# Feature Specification: R02-G24-01 — Crystal Quarry: playable rule kernel

**Feature Branch**: `531-crystal-quarry-playable-rule-kernel` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-01 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2401-###,
SC-R02G2401-###, T-R02G2401-###

**Input**: User description: the archived R02-G24-01 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Implement deterministic state transition and exact win/failure evaluation" for Crystal Quarry, with the canonical
overrides of ADR-0009 and Auto-Creator.md sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/531-crystal-quarry-playable-rule-kernel`; FR-R02G2401-###, SC-R02G2401-###,
  T-R02G2401-###.
- **Packaging (ADR-0009):** Crystal Quarry is experience R02-G24 (`r02-g24.crystal-quarry`, free) inside the single
  VisualCore app. The source's `Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore` become the experience
  module `Packages/ExperiencesRound02/CrystalQuarry`; this feature adds its pure Core with tests. Catalog registration,
  adapter and renderer come in later features of R02-G24 and its gate X-R02-G24.
- **Superseded parts of the source prompt:** the price and "no IAP" (free under the shared purchase controller); the
  Round 2 lock and per-round device campaign (ImplementationLock-100). The content count 86 (the catalog's "86
  solver-certified stages") is a milestone inside the levels of R02-G24-02: the canonical catalog is the archived
  100-level manifest (`python3 scripts/planning_index.py levels --experience R02-G24`: 20 levels in each of bands
  1 … 5, moves budgets 8 … 19, control emphases `expose gem`, `commit path`, `select fracture seam`, `rotate cleavage`
  and `split chunk`, 20 levels each). **Device-only items:** none (pure logic). **Owner-only items:** none.
- **Exactness:** the source's law (rock consists of bounded convex chunks from deterministic Voronoi seeds, split along
  known planes, not dynamic brittle simulation) is evaluated on a square lattice cross-section of the rock in integer
  arithmetic: chunk membership (nearest seed by squared distance with a fixed tie-break), cleavage planes, cut lengths,
  energy, gem seams, exposure and support are whole numbers or exact predicates, so every device splits the same rock
  the same way. The catalog's 0.008333 s timestep is the presentation clock of later features; the kernel counts
  actions and never reads a clock.
- **Shared features used:** R02-F03 (numbers), R02-F12 (convex clipping, here exact on the lattice), R02-F16 (grid and
  graph toolkit) and R02-F23 (puzzle contract: the kernel's rules are a puzzle contract, so R02-G24-02 can certify
  levels).
- **Model:** feature 521 (Erosion Painter's rule kernel) and feature 511 (Mycelium Architect's) for structure, stored
  form, records and refusals.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following the
shape of feature 521's answers (lattice, exact rule, cost, actions and limits, failure order and report) and the
archived design of R02-G24 (round2.md 6.24.2: Voronoi chunks split along known planes; truth metric "reachable exposed
seam count and stable chunk adjacency").

- Q: What is the lattice and how are the chunks formed? → A: a lattice of W × H cells (W 4 … 12, H 4 … 10), cells named
  (column, row) from (0, 0) at the top left, row increasing downward; the open face lies above row 0 and the bed below
  row H − 1. Four neighbours numbered clockwise from north: 0 N (0, −1), 1 E (1, 0), 2 S (0, 1), 3 W (−1, 0). The level
  lists 3 … 12 seeds at distinct cells; a cell belongs to the chunk of the seed with the least squared distance
  (Δc² + Δr²), ties to the lower seed index; a level whose chunk is not edge-connected is refused. 0 … 3 seeds are
  marked bedrock: their chunks are the quarry floor and may be neither split nor lifted. A piece is named by its first
  cell in ascending (row, column) order, so pieces need no stored ids. Impact: FR-R02G2401-001; SC-R02G2401-003.
- Q: What exactly is a cleavage plane, a split and its cost? → A: a plane is (direction, offset): horizontal k
  (1 … H − 1) puts rows r < k on one side; vertical k (1 … W − 1) columns c < k; rising diagonal k (1 … W + H − 2)
  cells with c + r < k; falling diagonal k (−(H − 2) … W − 1) cells with c − r < k. Planes run between cell centres, so
  every cell lies on one side. The level lists 2 … 16 distinct planes (its cleavage set). A split (cell, plane) divides
  the piece holding the cell into its cells on each side; both sides must be non-empty, else `r02-g24.action`. Its
  energy cost is the number of edge-adjacent cell pairs of that piece lying on different sides (1 … W·H). Splits apply
  in plan order, each to the pieces left by the earlier ones. Impact: FR-R02G2401-003; SC-R02G2401-003.
- Q: What are gem nodes and seams, and what is critical? → A: 2 … 16 gem nodes at distinct non-bedrock cells; 1 … 8 of
  them are targets; every target is critical, and the level may mark other nodes critical. 1 … 24 seams each join two
  nodes whose cells are within three cells of each other in each direction (Chebyshev distance 1 … 3); a seam may be
  marked critical. A split crosses a seam when both its nodes lie in the split piece on different sides of the plane.
  A cell is exposed when its north neighbour is off the face (row 0) or any neighbour lies in a lifted piece; the
  sides and the bed of the lattice are quarry walls, never open. A piece is supported when it holds a cell of row
  H − 1 or shares an edge with a supported piece that is not lifted. The reachable exposed seam count is the number of
  seams with both nodes exposed. Impact: FR-R02G2401-001, 004, 014.
- Q: Which actions, limits and refusals exist? → A: energy 1 … 99, action budget 1 … 24. `select(plane)` picks a plane
  of the cleavage set; `rotate` moves the selection to the first plane of the next direction present in the set
  (horizontal → vertical → rising → falling → horizontal); `split(cell)` adds a split of the piece holding the cell with
  the selected plane (one action; refused on a bedrock piece, when a side would be empty or the same split is already
  planned); `unsplit` removes the last planned split; `lift(cell)` adds a lift of the piece holding the cell after the
  planned splits (one action; refused on a bedrock piece or a piece already lifted); `unlift(cell)` removes the lift
  that names that piece; `commit` ("commit path") spends nothing and ends the level. Selecting, rotating, removing,
  committing and inspecting spend nothing; refusals `r02-g24.action` (out of range, locked, empty side, repeated),
  `r02-g24.budget` (no action left). Undo and redo restore plans and, from failed, undo returns to playing with the plan
  before the commit. Stages, records (begin, dismissTutorial, pause, resume as own kinds), refusals `r02-g24.stage`,
  `.stale`, `.malformed`, `.newer-schema`, `.level` and the stored form (JSON schema 1, sorted keys, fingerprint =
  SHA-256 of a canonical text, cells in ascending (row, column) order) follow features 511 and 521; the puzzle contract
  (R02-F23): the position is the plan, the moves are the legal planning actions from it, the goal test is that commit
  wins. Impact: FR-R02G2401-002, 006 … 011.
- Q: In which order is the commit judged and what does the report hold? → A: splits in plan order: before each, a cost
  above the energy left fails `energy` naming the step, the plane and the cost against the energy left (a cost equal to
  it is allowed); a split crossing a critical seam fails `gem` naming the step and the seam; then lifts in ascending
  piece-name order (the plan holds them as a set): a lift whose piece holds a critical node fails `gem` naming the node;
  then support: the first unsupported remaining piece (by its name) fails `collapse`; then exposure: the first target
  node not exposed (ascending (row, column)) fails `buried`; otherwise won. The report after every action holds the
  pieces after the planned splits, the energy spent and left, the lifted pieces, the supported pieces and the support
  graph, the exposed nodes and seams, the first failure and the predicted outcome, with words for each ("split 2:
  falling plane 3 across piece (2, 1), cost 4 of 9 energy left", "target (5, 3) exposed", "piece (0, 4) unsupported",
  "seams exposed 3 of 7"). Impact: FR-R02G2401-005, 014; SC-R02G2401-004.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Plan the breaks that open the rock onto the gem network (Priority: P1) 🎯

A player sees a slab of dark rock made of convex chunks, faint glowing seams inside it that join gem nodes into a
network, some gems marked critical, an energy gauge and a short list of cleavage planes the rock will split along. The
player selects a cleavage plane, turns it to another cleavage direction if needed and marks a split of one chunk along
it, then marks which loose pieces to lift away. When the plan is committed the splits are made in order, each spending
energy for the length of rock it breaks, the marked pieces are lifted out, and the level is won when every target gem
node lies open to the air and the rock left behind still stands on its bed.

**Why this priority**: this is the whole game.

**Independent Test**: from a constructed level, a known plan wins on commit; after every action the predicted pieces,
energy, exposure, support and outcome equal an independent computation.

**Acceptance Scenarios**:

1. **Given** a level and its known plan, **When** the plan is set up and committed, **Then** the level is won.
2. **Given** any action sequence, **When** it is applied twice, **Then** every state and the outcome are the same.
3. **Given** a cell, **When** the player inspects it, **Then** its chunk, its piece, whether it holds a gem node (target
   or critical), its seams, whether it is exposed and whether its piece is supported are reported in words and nothing
   changes.

### User Story 2 - A critical gem breaks, the energy runs out, the rock falls or a gem stays buried (Priority: P1)

Committing the plan fails the level when a split runs past the energy left, when a split crosses a critical seam or a
lift carries a critical gem away, when a lift leaves rock that no longer rests on the bed, or, once the plan is done,
when a target gem node is still buried. Each failure names its reason, the planned step, the place and the measured
value against the allowed one; the player can undo the commit and replan.

**Independent Test**: scripted sequences end failed with the named reason on the commit.

**Acceptance Scenarios**:

1. **Given** a plan whose second split costs more energy than is left, **When** it is committed, **Then** the level
   fails `energy` naming the step, the split and its cost against the energy left.
2. **Given** a failed commit, **When** the player undoes, **Then** play resumes with the plan before the commit.

### User Story 3 - Undo, redo and replay (Priority: P1)

The player undoes and redoes every action exactly; a recorded trace replays to the same states everywhere.

**Independent Test**: 500 seeded traces replay identically; undo restores exact fingerprints.

### User Story 4 - The life of a level and its stored form (Priority: P2)

A level loads, may show a tutorial, plays, pauses and ends; levels have a versioned stored form that refuses damage.

**Independent Test**: the state machine refuses actions in the wrong stage; levels round-trip and damaged forms are
refused.

### Edge Cases

- **A split that would leave one side empty:** refused without cost (the plane does not cross that piece).
- **A plane not in the level's cleavage set, or a direction the level does not allow:** refused without cost.
- **Splitting or lifting a bedrock piece (a chunk the level marks as quarry floor):** refused without cost.
- **Lifting a piece that is not loose (one that still supports another piece no other route supports):** allowed to be
  planned; the commit fails `collapse` naming the first piece left unsupported.
- **A split exactly at the energy left:** allowed; failure needs one more unit.
- **A cut between two cells that are joined by a critical seam:** the commit fails `gem` at that split, naming the seam.
- **A gem node on the rock's open top face from the start:** already exposed; a level whose target nodes are all
  exposed at load is never accepted.
- **Planning the same split twice or lifting the same piece twice:** refused without cost.
- **Splitting a piece already planned to be lifted, or removing the last split while a lift names one of the pieces it
  made:** refused without cost, so piece names never shift under a planned lift.
- **The action budget spent:** further planning actions are refused; committing is still allowed.
- **Ties in chunk membership (a cell equally near two seeds):** the lower seed index wins, so chunks never overlap.
- **A level with no cleavage plane that crosses any chunk, or nothing the player can lift:** never accepted.
- **Actions after the end:** every action is refused once the level is won or failed, except undo from failed.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2401-001**: A level MUST define a rectangular lattice cross-section of the rock (columns and rows of cells),
  the chunk seeds whose nearest-seed regions (squared distance, ties to the lower seed index) form the starting chunks,
  the bedrock seeds (whose chunks form the quarry floor), the open face (above the top row) and the bed (below the
  bottom row), the gem nodes with
  their seams (edges joining gem nodes), which nodes are targets and which seams and nodes are critical, the cleavage
  planes (direction and offset; directions horizontal, vertical, rising and falling diagonal), the energy, the action
  budget and whether it shows a tutorial. A level is refused when a value is out of range, a seed lies outside the
  lattice, two gem nodes share a cell, a seam joins non-adjacent nodes beyond the level's seam rule, no plane crosses
  a chunk, or the starting rock already exposes every target node.
- **FR-R02G2401-002**: The plan MUST consist of an ordered list of splits (a piece named by one of its cells and a
  cleavage plane) and a set of lifts (a piece named by one of its cells after the splits); each MUST respect the level's
  limits.
- **FR-R02G2401-003**: A split MUST divide the named piece exactly into the cells on each side of the plane (planes run
  between cell centres, so no cell lies on a plane); both sides MUST be non-empty; its energy cost MUST be the number
  of edge-adjacent cell pairs of the piece that the plane separates.
- **FR-R02G2401-004**: A cell MUST be exposed when one of its four neighbours is open: off the top face, or a cell of a
  lifted piece. A piece MUST be supported when it touches the bedrock or shares an edge with a supported piece that
  remains.
- **FR-R02G2401-005**: Committing MUST evaluate the plan in order and end the level: failed `energy` when a split costs
  more than the energy left; failed `gem` when a split separates the two cells of a critical seam or a lift removes a
  critical gem node; failed `collapse` when, after the lifts, a remaining piece is unsupported; otherwise failed
  `buried` when a target gem node is not exposed; otherwise won. Each failure MUST name the step, the place and the
  value.
- **FR-R02G2401-006**: An action MUST select a cleavage plane, rotate the selected plane to the next allowed direction,
  add a split to the plan, remove a planned split, add a lift, remove a lift, or commit; adding a split or a lift MUST
  spend one action; every action MUST be validated (cells, planes, limits, change, stage, budget, previous fingerprint)
  and refused without change when invalid. Selecting, rotating, removing, committing and inspecting spend nothing.
- **FR-R02G2401-007**: Undo and redo MUST restore exact states and fingerprints; replaying a record trace MUST
  reproduce every state.
- **FR-R02G2401-008**: The level's life MUST follow a defined state machine (loading, tutorial, playing, paused, won,
  failed, result); actions while paused are refused, never partly applied.
- **FR-R02G2401-009**: Levels MUST have a versioned stored form (schema 1) with a fingerprint; damaged, edited and
  newer forms MUST be refused; a later schema MUST migrate schema 1 forward.
- **FR-R02G2401-010**: The rules MUST be expressible as a puzzle contract (R02-F23).
- **FR-R02G2401-011**: Invalid requests MUST be refused with stable reason codes `r02-g24.*`; existing modules
  unchanged.
- **FR-R02G2401-012**: The source's invariants this kernel owns (time, input budget, goal, repeatability, undo, failure
  honesty, stability, save, renderer purity) MUST each have a named direct test and a seeded neighbouring-input check.
- **FR-R02G2401-013**: Every cell, chunk, piece, gem node, seam and plane MUST be identifiable without colour vision:
  the kernel names them in words (cells by column and row, planes by direction and position, energies, actions left).
- **FR-R02G2401-014**: The truth metric MUST be computed exactly and reported after every action, as the kernel's
  observability: the reachable exposed seam count (target nodes exposed of all, seams with both ends exposed), the
  stable chunk adjacency (pieces, supported pieces, the support graph), the energy spent and left, the first failure
  and the predicted outcome.

### Key Entities

- **Level**: lattice size, seeds, bedrock, open face, gem nodes, seams, targets, critical nodes and seams, cleavage
  planes, energy, action budget, tutorial flag, fingerprint.
- **Plan**: ordered splits (piece cell, plane), lifts (piece cell).
- **Rock state**: piece of each cell, piece adjacency, lifted cells, energy spent.
- **Commit report**: pieces, support, exposure, seams exposed, energy, first failure, outcome.
- **Action**: select plane, rotate plane, add split, remove split, add lift, remove lift, commit, undo, redo.
- **Play**: stage, plan, selected plane, actions spent, records, undo and redo stacks, failure.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2401-001**: For 500 seeded constructed levels the known plan wins and every refused action is refused with
  its named reason.
- **SC-R02G2401-002**: For 500 seeded action traces, replay reproduces every fingerprint and the outcome; undo of every
  action restores the exact earlier state.
- **SC-R02G2401-003**: Over 500 seeded runs, every chunk membership, split, cut cost, exposure, support and outcome
  equals an independent computation.
- **SC-R02G2401-004**: Failure happens on the commit with the reason named, including a split cost one unit either side
  of the energy left, a cut one cell either side of a critical seam and a lift one piece either side of collapse.
- **SC-R02G2401-005**: Levels round-trip exactly; damaged, edited and newer forms are refused.
- **SC-R02G2401-006**: Existing tests pass; the reference regression passes 7 of 7; each test under 10 seconds.

## Assumptions

- "Drag guided cleavage stroke" is adding a split along the selected plane through the piece under the stroke,
  "tap inspect mineral glow" is inspecting a cell, "rotate core" is the camera (presentation only, R02-G24-04); the
  manifest's `select fracture seam` (choose a plane), `rotate cleavage` (the next allowed direction), `split chunk`
  (add a split), `expose gem` (add a lift) and `commit path` (commit) map to the actions.
- The rock is judged on one lattice cross-section; the "voxel" depth, chunk meshes and seam glow of the signature
  shader are an extrusion drawn by later features and never change the judged state.
- "All target seam nodes exposed with host rock stability preserved" is the won rule; "critical gem is destroyed or
  energy limit reached" is the gem and energy failures; collapse and buried are the honest failures of the won rule's
  two halves.
- "Reachable exposed seam count and stable chunk adjacency" is the exact truth metric of FR-R02G2401-014.
- Levels and their certification (seeded lattice graph with cut-set path planning and exposed target constraints) come
  in R02-G24-02; drawing in R02-G24-03; gestures in R02-G24-04.
- Crystal Quarry opens rock by splitting chunks along fixed planes and lifting pieces away, not by cutting a single
  convex gem into facets (Faceted Forge, R02-G08) or carving terrain with water (Erosion Painter, R02-G23); its moves
  and its solution representation are its own.
- The game design is the project's own archived design; the code is original; no third-party data is used.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Deterministic state transition (select seam, rotate cleavage, split chunk, expose gem, commit path, budget) | FR-R02G2401-002, 006, 007, 008 |
| Bounded convex chunks from deterministic Voronoi seeds | FR-R02G2401-001 |
| Split along known planes, not dynamic brittle simulation | FR-R02G2401-003 |
| Exact win/failure evaluation (targets exposed with stability; critical gem or energy) | FR-R02G2401-004, 005 |
| Truth metric: reachable exposed seam count and stable chunk adjacency | FR-R02G2401-014; SC-R02G2401-003 |
| Puzzle contract for certification | FR-R02G2401-010 |
| Schema migration, error handling | FR-R02G2401-009, 011 |
| Invariants INV-01 … 05 and INV-07 … 10 (INV-06 content and INV-12 novelty belong to R02-G24-02; INV-11 is superseded by the free tier) | FR-R02G2401-012 |
| Accessibility (colour independence) | FR-R02G2401-013 |
| Observability | FR-R02G2401-014 |

## Negative Requirements / Excluded scope

- No rendering, gestures, generator, solver certification, adapter, catalog registration or persistence in this
  feature; no platform floating point in the rules; no device run before ImplementationLock-100.
