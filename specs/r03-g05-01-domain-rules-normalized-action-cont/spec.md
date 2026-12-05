# Feature Specification: R03-G05-01 — Color Alchemy Spires: domain rules and normalized action contract

**Feature Branch**: `r03-g05-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G05-01 (migration ledger, game feature of experience R03-G05) · FR-R03G0501-###,
SC-R03G0501-###, T-R03G0501-###

**Input**: the archived R03-G05-01 `/speckit-specify` prompt (round3.md 5.5.7, line 5444), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Color Alchemy Spires ("Stack color-transforming towers to turn
incoming beams into a target spectrum").

Canonical overrides:

- **Packaging (ADR-0009).** Color Alchemy Spires is experience R03-G05 (`r03-g05.color-alchemy-spires`, premium)
  inside the one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/ColorAlchemySpires` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `ColorAlchemySpiresCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G05 and its gate X-R03-G05.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic). **Owner-only
  items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G05`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "spectral constraint grid config" index. The source caps solver depth per world (14, 18, … 50 moves)
  and the number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their
  solver are R03-G05-02 and R03-G05-03. This feature defines the state, actions and predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).**
  - The source's state model ("discrete hue index h in Z_12; edge transfer h_next = (h + δ) mod 12; secondary glyph
    code") is exactly the shared hue ring that Prism Symphony (R03-G03) lifted into VisualCore: `HueStep` (Z_12,
    `adding`, `difference`, `distance`) and `HueGlyph` (the colour-free shape and marks). This game uses them and adds
    no hue arithmetic of its own.
  - The board is a rectangular grid of cells with orthogonal neighbours, the beams run along its rows and columns, and
    the exclusion is checked over orthogonal neighbour pairs. No shared VisualCore type gives these today, while at
    least one committed game (Colorfall Canyons, R02-G05) keeps its own row-major grid and neighbours and later
    chromatic-logic games of the catalogue are grids too. A game-free **cell grid** (row-major index, bounds, the cells
    of a row or column in travel order, orthogonal neighbour pairs in a stable order) is therefore proposed for
    `VisualCoreMath` (working name `CellGrid`). The plan compares the existing grid code read-only and adopts the
    shared type wherever it replaces the same lines with every pin unchanged.
  - Only the plinths, discs, spires, beams and play of Color Alchemy Spires live in the game's Core.
- **Shared features used.** The hue ring (`HueStep`, `HueGlyph`), R03-F07 (`LevelPipeline` and the R02-F23 puzzle
  contract `PuzzleRules`, so R03-G05-02 can certify levels) and `StableHash` (fingerprints).
- **Model.** R03-G01-01 … R03-G04-01 (Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago) set
  the pattern followed here: stored form, records, refusals, undo by snapshot and the plan-then-commit shape. Color
  Alchemy Spires shares no game type with them (see "Rejection as a duplicate").

## Product meaning

A small square of glass plinths floats in the dark. Beams of coloured light cross it: some run along a row from the
west edge to the east, others down a column from the north edge to the south, each at one of up to three heights. Every
beam leaves its source with a fixed hue on a twelve-step colour wheel and must arrive at its receiver with a target
hue.

The player builds spires. A spire is a stack of up to three glass discs on a plinth, one disc per height. Each disc
turns light by its transfer δ (one to eleven steps round the wheel). A beam is turned only by the disc at its own
height on each plinth it crosses: a beam's hue after a plinth is its hue before plus that disc's δ, modulo 12, and an
empty height leaves it unchanged. Because a row beam and a column beam may cross the same spire at different heights,
the order in which discs are stacked matters: putting a disc on top changes only the height it lands on.

Discs come from a limited tray of kinds, each with a count. The player places a disc of a kind on top of a plinth's
stack or lifts the top disc back into the tray. Two discs at the same height on orthogonally neighbouring plinths must
not turn light by the same δ (the unique-neighbour exclusion: neighbouring glass of one height never shows one colour).
Some spires are fixed by the level and cannot be changed. The level is solved when every beam reaches its receiver
with its target hue and no neighbour pair conflicts.

The truth is CPU integer arithmetic on the shared hue ring. The renderer only portrays snapshots.

### Decisions recorded at specify (autonomous, owner delegation)

- **Geometry of the truth.** Cells, heights and travel order are integers; no coordinate, angle or float enters the
  judgement. The glass, radial gradients and light tubes of the source's hero art are the renderer's (R03-G05-04 and
  R03-G05-05).
- **"Held for 7 fixed ticks".** The judgement depends only on the stacks, so a solved board stays solved on every
  tick until the next action. The level stores `hold: 7`, the length of the glow the renderer shows, and the kernel
  reports it.
  - Rejected: making the player wait 7 ticks before a commit counts (an artificial wait timer, which the source
    forbids).
- **Move cost.** Placing or lifting a disc costs 1 move. Undo, redo, restart and commit are free.
- **Commit outcome.** A commit that solves sets `solved`; one that does not sets `blocked(reason)` while moves remain
  and `failed(.noMovesLeft)` when none remain. A level may carry `certifiedImpossible: true` only in negative fixtures;
  committing on it fails with `.impossible`.
- **Reported reason.** The first beam in beam order whose arrival hue differs from its target (`wrongHue(beam)`),
  else the first conflicting neighbour pair in the shared grid's pair order, and for that pair the lowest height
  (`conflict(cell, cell, height)`). One reason only; the judgement still carries every beam's arrival hue and every
  conflict.
- **Puzzle contract.** The `PuzzleRules` state is every buildable plinth's stack (disc kinds bottom to top); the tray
  counts follow from it. Moves are, for each buildable plinth in row-major order, a place of each disc kind in kind
  order and then a lift; `apply` refuses (returns nil) a place with no disc of that kind left or on a full stack, and a
  lift from an empty stack. The move budget is not part of the puzzle state.
- **Scope of the archived clarify list.** Only the stored level schema (schema 1, canonical JSON) is decided here;
  camera, gesture timing, geometry, shading, persistence, catalog and resource caps belong to later R03-G05 features.

## Clarifications

### Session 2026-12-04

Answered autonomously under the owner's standing delegation, taking the safest well-supported option each time, as in
R03-G01-01 … R03-G04-01. Facts checked read-only in committed code: `HueStep` (`init?(_:)`, `init(wrapping:)`,
`adding(_:)`, `difference(to:)`, `distance(to:)`, `glyph`, `name`; plain-integer coding refusing values outside
0 … 11), `HueGlyph` (shape 0 … 3, marks 1 … 3, `text`), `PuzzleRules` (`rulesID`, `moves(in:)`,
`apply(_:to:) -> State?`, `isSolved(_:)`, with `State` and `Move` `Hashable & Codable & Sendable`),
`StableHash.sha256Hex(_:)`, and Colorfall Canyons' grid: cell = row · columns + column, `neighbours(of:)` in the order
east, south, west, north, written twice (in `ColorfallCanyonsLevel` and again inside its generator's draft).

- Q: Which way is the board oriented, and in which order are neighbours and pairs listed? → A: As Colorfall Canyons
  already does: row-major cells (cell = row · columns + column), row 0 at the north edge; the 4-neighbours of a cell in
  the order east, south, west, north; the neighbour pairs row-major, each cell with its east then its south neighbour.
  Row beams run west to east and column beams north to south. The shared cell grid gives exactly these, so Colorfall
  Canyons can adopt it for both of its copies with every pin unchanged.
  - Rejected: a south-up orientation (it would differ from the only committed grid and block the adoption); eight
    neighbours (the exclusion is orthogonal, counterexample 3).
- Q: May two disc kinds of the tray share a transfer? → A: No. Transfers are distinct and stored in ascending order,
  so a kind is identified by its turn and its colour, the conflict rule (equal δ) is the same as "same kind", and the
  puzzle never lists two moves that give the same board.
  - Rejected: repeated transfers (two indistinguishable glass colours, duplicate puzzle moves and a larger search).
- Q: How do the starting stacks relate to the tray counts? → A: A kind's count is the total number of its discs on the
  plinths and in the tray. The starting stacks of plinths draw on it, so the tray at the start holds count minus the
  discs already placed, and a lifted starting disc returns to the tray like any other. Fixed spires never draw on the
  tray.
  - Rejected: counts that exclude the starting stacks (the same level would have two readings of its tray).
- Q: When several neighbour pairs conflict, which one is reported? → A: The first pair in the shared grid's pair order,
  and for that pair its lowest conflicting height. The judgement lists every conflict (pair and height) in that same
  order.
  - Rejected: heights outer (a conflict at height 0 at the far corner would hide one at height 1 beside the first
    beam, so the reported reason would jump around the board as the player builds).
- Q: Which boards does the judgement digest of FR-R03G0501-011 cover, and what is the beam trace hash? → A: The digest
  covers every board reachable from the start by puzzle moves (place and lift, ignoring the budget), visited
  breadth-first in move order and defined only when there are at most 4,096; it hashes each board's stacks and its
  judgement. The trace hash of a board hashes, for every beam in beam order, its hue after every cell it crosses in
  travel order.
  - Rejected: enumerating every stacking of every plinth (it ignores the tray and grows past any bound).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned state that loads the same everywhere (Priority: P1)

A level is stored as versioned data. It holds:

- the board size (rows and columns) and each cell's kind: a buildable plinth, a rock (no spire, beams pass unchanged)
  or a fixed spire with its preset stack;
- the number of heights (1 … 3);
- the tray: disc kinds, each with a transfer δ and a count;
- the beams, each along one row (west to east) or one column (north to south) at one height, with a source hue and a
  target hue;
- the starting stacks of the buildable plinths (usually empty), the move budget and the hold length (7).

Loading a level and reading back its canonical form gives the same bytes and the same fingerprint on every platform.

**Independent Test**: a fixed level round-trips through encode and decode byte for byte, and its fingerprint equals a
pinned value on the host and both simulators. A level with any field out of range is refused, and the refusal names
that field.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded, decoded and encoded again, **Then** the bytes are equal and the
   fingerprints match.
2. **Given** a level with a δ of 0 or 12, two beams on one row at one height, a beam at height 3 on a 2-height board,
   a starting stack that uses more discs of a kind than the tray holds, or a fixed spire whose own discs conflict with
   each other's neighbours, **Then** loading is refused with a typed error and a reason code.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

Every input becomes a `ColorAlchemySpiresAction`: place a disc of kind *k* on cell *c*, lift the top disc of cell *c*,
undo, redo, restart or commit. Each action carries a stable control id and the tick it was made on. An illegal action
is rejected with a typed reason and a visual cue, and the state is unchanged. The illegal cases are:

- an unknown control (a cell outside the board), a rock or a fixed spire;
- an unknown disc kind, a kind with none left in the tray, or a full stack;
- a lift from an empty stack;
- an action after the level has ended;
- an action over budget;
- a stale tick.

**Independent Test**: a fixed script of actions produces a fixed sequence of states and rejections. Every rejected
action leaves the state fingerprint unchanged and gives the expected reason.

**Acceptance Scenarios**:

1. **Given** an empty plinth on a 3-height board and a tray with two discs of kind 0, **When** the player places kind
   0 three times, **Then** the first two are accepted (heights 0 and 1) and the third is rejected with `trayEmpty`.
2. **Given** a full stack of three discs, **When** the player places another, **Then** it is rejected with
   `stackFull`; lifting returns the top disc to the tray.
3. **Given** a fixed spire, **When** the player places or lifts on it, **Then** the action is rejected with
   `fixedSpire`.
4. **Given** a budget of 14 moves with 14 spent, **When** the player places a disc, **Then** the action is rejected
   with `budgetExhausted`. Undo and restart still work.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The level is won when every beam's arrival hue equals its target and no two orthogonally neighbouring cells hold discs
of the same δ at the same height. A beam's arrival hue is its source hue plus the δ of every disc at its height on the
cells it crosses, in travel order, on the shared hue ring.

**Independent Test**: fixed boards are each judged against an independent evaluation in the test (every beam re-traced
cell by cell with plain integer arithmetic modulo 12, every neighbour pair re-checked by brute force over all cell
pairs):

- one that wins;
- one with one beam a single step short of its target;
- one where a disc stacked in the wrong order turns the column beam instead of the row beam;
- one with a same-height conflict between neighbours;
- one where two discs of equal δ sit diagonally (no conflict) and one where they sit at different heights (no
  conflict);
- one where a fixed spire supplies part of the turn.

**Acceptance Scenarios**:

1. **Given** the level's witness stacks, **When** the player commits, **Then** the result is `solved` with every
   beam's arrival hue reported.
2. **Given** stacks that give every beam its target but put two discs of δ 4 at height 1 on neighbouring plinths,
   **Then** the result is `blocked(.conflict)` naming that pair, never `solved`.

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

The level reports `failed` with a reason in two cases:

- a commit that does not win when no moves remain;
- an impossible state certificate (no stacking can satisfy the beams and the exclusion), when the level carries one.

An action over budget is rejected, not failed. Undo restores the exact previous state, including the moves spent and
the tray. Undo also works from `failed`. Restart returns to the level's start.

**Independent Test**: a scripted sequence reaches `failed`, then undo returns the exact earlier fingerprint, and
restart returns the start fingerprint. A failure never changes the stored level.

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the R03-F07 pipeline and its validator can generate and certify
Color Alchemy Spires levels in R03-G05-02.

- The moves are the places and lifts of clarification "Puzzle contract", always listed in the same order.
- The solved state is the win predicate.
- `rulesID` is `r03-g05-color-alchemy-spires`.

**Independent Test**: on a small fixed level, `PuzzleValidator.certify` with a known 3-move solution reports `valid`,
with shortest length 3.

### Edge Cases

- **Hue wrap:** a sum of transfers wraps modulo 12 through `HueStep.adding`; no hue leaves 0 … 11 and a δ of 11 is a
  turn of −1.
- **Order matters:** two discs swapped between heights 0 and 1 of one spire turn different beams; the stack is stored
  bottom to top and never sorted.
- **Lift exposes:** lifting the top disc changes only that height; the discs below stay, so a lift never turns a beam
  at another height.
- **Rocks:** a rock holds no spire and a beam crosses it unchanged; it is never a neighbour in the exclusion.
- **Fixed spires:** their discs turn beams and take part in the exclusion like any other disc, and they do not draw on
  the tray.
- **Diagonals and heights:** the exclusion compares only orthogonal neighbours at the same height; diagonal neighbours
  and different heights never conflict.
- **Empty board:** with no disc placed, every beam arrives with its source hue; a level whose sources already equal
  their targets and has no conflict is refused on load (nothing to do).
- **Too many elements:** a board larger than 6 × 6, more than 3 heights, 6 disc kinds, 9 discs of a kind, or more than
  one beam per row or column at one height is refused on load.
- **Stale actions:** an action whose tick is older than the last applied action is rejected (`staleTick`). Equal ticks
  are allowed. Rejections are part of a replay and reproduce the same fingerprint and reason.
- **Ended level:** after `solved` or `failed` a place, lift or commit is rejected with `levelEnded`; undo, redo and
  restart still work (undo from `solved` returns to the stacks before the solving commit).
- **Near-similar hues (source numeric risk):** hues are steps of the ring, never mixed or blended, so two hues are
  either equal or at least one step apart; every hue has its colour-free glyph (`HueGlyph`) for later presentation.
- **Fake additive mixing (source numeric risk):** two beams crossing one spire never mix; each keeps its own hue and is
  turned only by the disc at its own height.
- **Accessibility:** this kernel has no UI. Its status values and each stack ("height 0: turn 4, triangle two marks")
  are text-describable for later features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0501-001**: A level MUST be versioned, integer-only data holding the board size, every cell's kind (plinth,
  rock or fixed spire with its stack), the height count, the tray (disc kinds with δ and count), the beams (row or
  column, index, height, source hue, target hue), the starting stacks, the move budget and the hold length (7), within
  the limits of the input schema.
- **FR-R03G0501-002**: A level's canonical encoding MUST be deterministic: sorted keys, LF line endings, integers only.
  Its fingerprint is the SHA-256 of that encoding (`StableHash`).
- **FR-R03G0501-003**: Loading MUST refuse invalid data with a typed error and a reason code (`r3-g05.*`), naming the
  first bad field in a stated order.
- **FR-R03G0501-004**: Hue arithmetic and glyphs MUST come from the shared hue ring (`HueStep`, `HueGlyph`); the game
  MUST add no hue type, modulo-12 helper or glyph code of its own.
- **FR-R03G0501-005**: A shared, game-free cell grid in `VisualCoreMath` MUST give the row-major index of a cell, the
  bounds check, the cells of a row (west to east) and of a column (north to south), the 4-neighbours of a cell in the
  order east, south, west, north, and the orthogonal neighbour pairs in a stable order (row-major, east neighbour
  before south neighbour; row 0 is the north edge), with `///` docs, an API baseline update and
  its own tests. Existing grid code that the shared type replaces line for line MUST adopt it with every stored byte,
  digest and pin unchanged; the plan names which.
- **FR-R03G0501-006**: A beam's arrival hue MUST be its source hue plus, for every cell it crosses in travel order, the
  δ of the disc at the beam's height on that cell (none on a rock, an empty height or a lower stack), on the shared hue
  ring.
- **FR-R03G0501-007**: The win predicate MUST hold when every beam arrives with its target hue and no orthogonal
  neighbour pair holds discs of equal δ at one height. It depends only on the stacks and the level, never on the tick.
  A non-solving judgement names one reason, in the order of the decision "Reported reason".
- **FR-R03G0501-008**: Actions MUST be normalized into `ColorAlchemySpiresAction` (place, lift, undo, redo, restart,
  commit, with a control id and a tick) and validated in the order: level ended, stale tick, control id, cell, kind,
  tray, stack, budget. Rejection returns `ActionRejected(reason, cue)` and leaves the state unchanged. Undo and redo
  with nothing to undo or redo are rejected (`nothingToUndo`, `nothingToRedo`).
- **FR-R03G0501-009**: Play MUST provide undo and redo by snapshot (moves spent and tray included), restart, and the
  result states `playing`, `solved`, `blocked(reason)` and `failed(reason)`.
- **FR-R03G0501-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g05-color-alchemy-spires`, moves of
  place and lift per buildable plinth in a fixed order, and solved equal to the win predicate. `PuzzleValidator.certify`
  MUST certify a small fixed level.
- **FR-R03G0501-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a trace
  hash of every beam's hue after every cell of a board, and a digest of the judgements of every reachable board of a
  small fixed level, MUST hash equal on the host and both simulators.
- **FR-R03G0501-012**:
  - The target `ColorAlchemySpiresCore` and its tests MUST be added to `Packages/ExperiencesRound03`.
  - Its host tests MUST run in CI with the package's existing job.
  - No app target or scheme is added, and no existing target changes behaviour.

### Input schema (the stored level, proposal)

```text
schema: 1
id: "r03-g05-L001" (lowercase slug)
rows: 2…6, columns: 2…6, heights: 1…3
cells: row-major list of rows · columns entries, each
       { kind: "plinth" | "rock" | "fixed", stack: [disc kind] (bottom to top, 0…heights; "rock": empty;
         "fixed": 1…heights discs; "plinth": the starting stack, usually empty) }
tray: [ { transfer: 1…11, count: 1…9 } ] (1…6 kinds; kinds are list indices; transfers distinct, ascending)
beams: [ { axis: "row" | "column", index: 0…rows−1 or 0…columns−1, height: 0…heights−1,
           source: 0…11, target: 0…11 } ] (1…12; at most one beam per row or column at each height)
budget: 1…50 moves; hold: 7; certifiedImpossible: false (true only in negative fixtures)
```

Impossible states, each refused:

- a cell list whose length is not rows · columns, a rock with discs, a fixed spire with no disc, a stack taller than
  the height count, a disc kind outside the tray;
- starting stacks on plinths that use more discs of a kind than its count (fixed spires do not draw on the tray);
- a transfer of 0 or ≥ 12, a count of 0, more than 6 kinds, a repeated transfer or kinds not in ascending transfer
  order;
- a beam index outside the board, a height outside the heights, two beams on one line at one height;
- two fixed spires that already conflict with each other (an unwinnable board);
- a level whose start already satisfies the win predicate;
- an encoding that is not canonical (decoding accepts only the canonical bytes, so a level's fingerprint always
  belongs to its content).

### Key Entities

- **Level**: id, board size, heights, cells, tray, beams, budget, hold.
- **State**: the level fingerprint, every plinth's stack, the tray counts left, the moves spent, the last tick and the
  status.
- **Action**: the kind (place, lift, undo, redo, restart or commit), the cell, the disc kind, the control, and the
  tick.
- **Rejection**: the reason and the cue.
- **Judgement**: every beam's arrival hue and whether it matches, every conflicting neighbour pair with its height,
  and the reason reported when not solved.

## Success Criteria *(mandatory)*

- **SC-R03G0501-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0501-002**: At least 12 invalid-level cases are each refused with their reason code.
- **SC-R03G0501-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections. 100% of
  rejected actions leave the fingerprint unchanged.
- **SC-R03G0501-004**: The judgements of at least 8 fixed boards equal an independent evaluation in the test. They
  cover: win, a beam one step short, a stacking-order swap, a same-height conflict, a diagonal non-conflict, a
  different-height non-conflict, a fixed spire's contribution and a δ-11 wrap.
- **SC-R03G0501-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases, including undo from `failed`.
- **SC-R03G0501-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 on the fixed small level, and rejects
  1 level whose witness does not solve.
- **SC-R03G0501-007**: The shared cell grid passes its own tests (indices, bounds, travel order, neighbour pairs on
  every size 2 … 6 × 2 … 6); the beam trace hash and the judgement digest of the small level are equal on 3 of 3
  platforms.
- **SC-R03G0501-008**:
  - The new target's host tests run in CI.
  - Every game that adopts the shared cell grid passes its tests unchanged (every pin, digest and trace hash equal).
  - The VisualCore API baseline changes only by the new cell-grid declarations.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; the kernel has no random
  source, no wall clock and no shader (GLSL portability is first tested in R03-G05-04). The tick on each action is only
  checked for monotonicity. Replays are compared by the fingerprint after each action, and the trace hash and judgement
  digest prove that the platforms agree.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue (`shakeSpire`,
  `lockSpire`, `flashTray`, `flashBudget` or `none`) for later presentation.
  - `shakeSpire`: an unknown control (a cell outside the board), a rock, a full stack or a lift from an empty
    stack;
  - `lockSpire`: a fixed spire;
  - `flashTray`: an unknown disc kind or a kind with none left (`trayEmpty`);
  - `flashBudget`: an action over budget;
  - `none`: a stale tick, an ended level, nothing to undo and nothing to redo.
- **UI behaviour:** none in this feature. Plinths, spires, beams and status are presented in R03-G05-04 and later; the
  renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups.
- **Limits:** a 6 × 6 board of 3 heights, 6 disc kinds of at most 9 discs, 12 beams. One judgement traces at most
  12 beams over 6 cells and checks 60 neighbour pairs at 3 heights, so it is a few hundred integer steps. The judgement
  digest of FR-R03G0501-011 enumerates every reachable board and is defined only for levels of at most 4,096 reachable
  boards, so its work is bounded too.

## Counterexamples (real cases the rules must catch)

1. **Additive colour mixing.** A row beam of hue 0 and a column beam of hue 4 cross one spire; a renderer that blends
   them shows hue 2 on both exits and the eye accepts the target. The kernel never mixes: each beam keeps its own hue
   and is turned only by the disc at its own height, so the row beam arrives with hue 0 plus its turns, and the level
   is `blocked(.wrongHue)` unless that is its target.
2. **Sorting the stack.** A level is solved by kind 2 at height 0 and kind 0 at height 1. A store that sorts each
   stack by kind (to make boards compare equal) swaps the discs, turns the row and column beams by the wrong amounts
   and reports a solved board as unsolved. Stacks are stored bottom to top and never sorted; the fingerprint keeps
   their order.
3. **Diagonal conflict.** Two discs of δ 5 at height 0 on cells (1, 1) and (2, 2) touch only at a corner. A
   neighbourhood of eight cells would call them a conflict and refuse the only solution; the exclusion uses the four
   orthogonal neighbours of the shared cell grid, and the board is solved.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Color Alchemy Spires rules. None
exists. It never adds a second hue ring, glyph code, puzzle contract or fingerprint. It is distinct from:

- Prism Symphony (R03-G03), the other chromatic-logic game: three voices pass along fixed paths of prisms whose
  transfers the player turns, and three-hue chords must sound at junctions. Here the player builds spires disc by
  disc from a limited tray on a grid, beams along rows and columns at different heights are turned only by the disc at
  their own height, and every beam must reach one target hue; there are no chords and no fixed paths of prisms.
- Colorfall Canyons (R02-G05): colour flows down a terrain; here light runs straight along a grid and is turned in
  steps of a twelve-step ring.
- Harmonic Helix, Ripple Clockwork and Harmonic Archipelago (R03-G01, G02, G04): waves and timing in space; here the
  truth has no geometry beyond a grid of cells and heights.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core and of the shared cell grid (fingerprints,
  trace hash and judgement digest on both runtimes), each with run-check evidence.
- Every adopting game's host and simulator tests pass on the shared cell grid with every pin unchanged.
- CI runs the new target.
- The VisualCore API baseline and documented-API checks pass.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- A shared cell-grid source in `VisualCoreMath`, with its tests and README row (name chosen by the plan).
- The adoptions of the shared cell grid that the plan names (no change of behaviour).
- `Packages/ExperiencesRound03/Package.swift`: targets `ColorAlchemySpiresCore` and `ColorAlchemySpiresCoreTests`
  added.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresField.swift`: beam tracing, the exclusion and
  the judgement.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresPuzzle.swift`: the `PuzzleRules`
  conformance.
- Tests in `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/`.
- `.github/workflows/ci.yml`: unchanged unless the round-three host job filters by name.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G05 joins the four integrated
  round-three games there. It is linked into the app only from R03-G05-10 as a candidate and integrated at X-R03-G05.
- Hues are readable as numbers and as the shared glyphs; colour alone is never required.
- The traceability to the two prior completions (Prism Symphony and Harmonic Archipelago at X-R03-G03 and X-R03-G04)
  is the reuse of the hue ring, the puzzle contract, the stored-level conventions and the presenter pieces already in
  VisualCore, all committed and tested.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 5363–6427: the design, the level manifest, the scenarios and the
    prompts.
  - `docs/catalog/experience-catalog.json`: R03-G05 (golden seed `3a3459ae096a`).
  - Auto-Creator.md section 9.1, the R03-G05 card.
