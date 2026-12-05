# Feature Specification: R03-G06-01 — Gradient Locksmith: domain rules and normalized action contract

**Feature Branch**: `r03-g06-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G06-01 (migration ledger, game feature of experience R03-G06) · FR-R03G0601-###,
SC-R03G0601-###, T-R03G0601-###

**Input**: the archived R03-G06-01 `/speckit-specify` prompt (round3.md 5.6.7, line 6509), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Gradient Locksmith ("Rotate color wheels around a 3D lock until
matching hues align").

Canonical overrides:

- **Packaging (ADR-0009).** Gradient Locksmith is experience R03-G06 (`r03-g06.gradient-locksmith`, premium) inside
  the one VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/GradientLocksmith` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `GradientLocksmithCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G06 and its gate X-R03-G06.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price and "no IAP" are superseded. Entitlement comes from the shared purchase controller (premium,
    UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G06`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "spectral constraint grid config" index. The source caps solver depth per world (14, 18, … 50 moves)
  and the number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their
  solver are R03-G06-02 and R03-G06-03. This feature defines the state, actions and predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-05; the kernel builds on them (proposal) and re-implements none of them.
  - **Hue ring** (`Packages/VisualCore/Sources/VisualCoreMath/HueRing.swift`): `HueStep` (Z_12, `init?(_:)`,
    `init(wrapping:)`, `adding(_:)`, `difference(to:)`, `distance(to:)`, `glyph`, `name`) and `HueGlyph` (shape and
    marks, `text`). The source's "discrete hue index h in Z_12; edge transfer h_next = (h + δ) mod 12; secondary glyph
    code" is exactly this ring, lifted by Prism Symphony (R03-G03) and used by Color Alchemy Spires (R03-G05). The
    game adds no hue arithmetic or glyph code of its own.
  - **Cell grid** (`Packages/VisualCore/Sources/VisualCoreMath/CellGrid.swift`): `CellGrid` and `CellPair`, lifted
    by R03-G05-01. The lock face is a grid of wheels × spokes: row = wheel (row 0 the innermost, the "north" edge of
    the grid), column = spoke. `columnCells(_:)` gives a spoke's radial line from the core outward, `rowCells(_:)` a
    wheel's spokes, and the south pairs of `pairs` (second = first + columns) are exactly the seam pairs of the
    exclusion, in the order seam-major, then spoke. No change to `CellGrid` is needed: the angular wrap of a wheel is
    the modulo of its own sector index, never a grid neighbour.
  - **Ring arithmetic** (`Packages/VisualCore/Sources/VisualCoreMath/RingTurns.swift`): `RingTurns.distance` and
    `RingTurns.plan` give a wheel's shorter-way distance min(d, S − d) and its plan of ±1 turns on a ring of S
    positions; the kernel's fewest-turn reading of a wheel uses them.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (`PuzzleRules.swift`, with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`
    (`PuzzleValidator.swift`), `LevelPipeline` (`LevelPipeline.swift`) and `LevelWitness` (`LevelWitness.swift`), so
    R03-G06-02 and R03-G06-03 can certify levels and witnesses.
  - **Product search and refutation** (`Packages/VisualCore/Sources/VisualCoreSimulation/ProductRefutation.swift`):
    `ProductSearch`, `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`, the game-free depth-first
    search with prefix pruning that the R03-G05-02 solver uses. One variable per turnable wheel with domain size S is
    exactly the source's "constraint propagation + backtracking with uniqueness proof": a finished search with
    solution count 1 is a uniqueness proof, and one with count 0 is the impossibility certificate. This feature only
    makes the judgement usable as its prefix test (FR-R03G0601-007); the solver itself is R03-G06-02.
  - **Fingerprints and errors**: `StableHash` (`VisualCoreMath/StableHash.swift`, `sha256Hex(_:)`) and
    `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`) for the load errors.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`), `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`), `HueGlyphClue` (`VisualCoreParameters/HueGlyphClue.swift`)
    and `RingTwist` with `SteppedDrag` (`VisualCoreScenes/SteppedControls.swift`, the ring-twist drag of R03-G06-06).
  - **Not used, and why:** `BoundedStacks` (the lock has no stacks). No shared "certified fixture" type exists; a
    certified fixture here is a level plus a witness that `PuzzleValidator.certify` accepts. No shared gear-train type
    existed (Ripple Clockwork's gears are wave gears with phases and ratios, not coupled ring turns). At plan time
    (2026-12-05) Moonlit Mechanism's train (R02-G14, gears following lower-index parents with alternating direction)
    was found to hold the same chain walk, so the plan lifts it into VisualCore as the game-free `DriveTree`.
  - Only the lock, its wheels, paintings, gears and pins, and the play of Gradient Locksmith live in the game's Core.
- **Model.** R03-G01-01 … R03-G05-01 (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and
  Color Alchemy Spires) set the pattern followed here: stored form, records, refusals, undo by snapshot and the
  plan-then-commit shape. Gradient Locksmith shares no game type with them (see "Rejection as a duplicate").

## Product meaning

A lock floats in the dark: a glass core ringed by up to five concentric wheels. Every wheel is painted with S coloured
sectors (3 … 12), the same S for the whole lock, so the sectors of all wheels line up along S radial spokes. Each
sector shows one hue of the twelve-step colour wheel, and the painting of a wheel never changes. The core (wheel 0)
never turns.

The player turns wheels, one sector step at a time, clockwise or anticlockwise. A turn moves the whole painting of
that wheel by one spoke, so every hue on it faces a new neighbour. Some wheels have no handle: they are geared to
another wheel and turn whenever it turns, one step with it or one step against it.

Between two neighbouring wheels lies a seam. Some places on a seam carry a pin: a lit notch with a transfer δ (one to
eleven steps round the colour wheel). A pin is satisfied when the outer wheel's hue at that spoke is the inner wheel's
hue plus δ, modulo 12 (the source's edge transfer h_next = (h + δ) mod 12). Everywhere else on a seam the unique-
neighbour exclusion holds: the two wheels must show different hues at that spoke. The lock opens when every pin is
satisfied and no unpinned seam place shows one hue on both sides.

The truth is CPU integer arithmetic on the shared hue ring and on offsets modulo S. The renderer only portrays
snapshots.

### Decisions recorded at specify (autonomous, owner delegation)

Each decision is an assumption taken under the owner's standing delegation, with the rejected options named.

- **Geometry of the truth.** A lock is W wheels (2 … 6) of S sectors (3 … 12). Wheel w has a painting
  `hues[w][k]` (k = 0 … S − 1) and an offset r_w in 0 … S − 1. The hue wheel w shows at spoke p is
  `hues[w][(p − r_w) mod S]`; a turn by +1 sets r_w to (r_w + 1) mod S (each sector moves to the next spoke). No
  angle, coordinate or float enters the judgement; tori, glass and light tubes are the renderer's (R03-G06-04,
  R03-G06-05).
  - Rejected: a different sector count per wheel (spokes would not line up and a seam would have no exact pairs);
    continuous angles (floating point in the truth).
- **Wheel kinds.** Wheel 0 is always the fixed core. Every other wheel is `free` (it has a handle), `fixed` (it never
  turns) or `geared` (no handle; it has one driver wheel and a sign σ = +1 or −1). Turning a free wheel by s ∈ {+1, −1}
  turns every wheel geared on it by σ · s, and so on along the gear chain (each geared wheel's driver is a free or
  geared wheel nearer the core, never fixed, so the drivers form no cycle). Additions modulo S commute, so the order
  of propagation never
  matters.
  - Rejected: geared wheels that may also be turned directly (the gear would only change the move count, and
    counterexample 3 would vanish); a geared wheel driven by a fixed wheel (a jammed gear train: refused on load, the
    source's "invalid component collisions").
- **Paintings.** Two sectors next to each other on one wheel (including sector S − 1 and sector 0) never carry one hue
  (the exclusion along a ring, checked once on load because turning never changes it), and no painting is mapped onto
  itself by a turn of 1 … S − 1 steps (aperiodic), so different offsets of a wheel always look different and a
  uniqueness proof over offsets is a uniqueness proof over what the player sees.
  - Rejected: symmetric paintings (two offsets indistinguishable on screen but distinct in the truth, so a "unique"
    level would have two equal-looking answers).
- **Pins.** A pin is (seam s, spoke p, δ) with s in 0 … W − 2 (between wheel s and wheel s + 1), p in 0 … S − 1 and
  δ in 1 … 11; at most one pin per seam place; pins are stored sorted by seam, then spoke. The "target spectral
  pattern" of the source is this set of pins.
  - Rejected: δ = 0 (a pin would demand equal hues, contradicting the exclusion that the pin replaces); target hues
    per spoke on the outer wheel only (the relation between wheels, not an absolute colour, is the lock's idea).
- **"Held for 8 fixed ticks".** The judgement depends only on the offsets, so an open lock stays open on every tick
  until the next action. The level stores `hold: 8`, the length of the opening glow the renderer shows, and the kernel
  reports it.
  - Rejected: making the player wait 8 ticks before a commit counts (an artificial wait timer, which the source
    forbids).
- **Move cost.** A turn of a free wheel costs 1 move, however many geared wheels it drags. Undo, redo, restart and
  commit are free.
- **Normalized action, not gestures.** The source's "local scene coordinates and deterministic quantization" belong
  to the touch feature (R03-G06-06, through the shared `RingTwist` and `SteppedDrag`): a drag of n whole steps becomes
  n turn actions. This feature's action carries the wheel, the direction ±1, a stable control id and the tick.
- **Commit outcome.** A commit that opens the lock sets `solved`; one that does not sets `blocked(reason)` while moves
  remain and `failed(.noMovesLeft)` when none remain. A level may carry `certifiedImpossible: true` only in negative
  fixtures; committing on it fails with `.impossible`.
- **Reported reason.** The first unmet pin in pin order (`pinUnmet(seam, spoke)`), else the first seam place in
  conflict in seam-major, then spoke order, the order of the south pairs of the shared cell grid
  (`conflict(seam, spoke)`). One reason only; the judgement still carries every pin's state and every conflict.
- **Puzzle contract.** The `PuzzleRules` state is every wheel's offset (wheel 0 always 0). Moves are, for each free
  wheel in wheel order, a turn by +1 and then a turn by −1; `apply` refuses (returns nil) only a move that names a
  wheel that is not free. The move budget is not part of the puzzle state.
- **Scope of the archived clarify list.** Only the stored level schema (schema 1, canonical JSON) is decided here;
  camera, gesture timing, geometry, shading, persistence, catalog and resource caps belong to later R03-G06 features.

## Clarifications

### Session 2026-12-05

Answered autonomously under the owner's standing delegation, taking the safest well-supported option each time, as in
R03-G01-01 … R03-G05-01. Facts checked read-only in committed code: `HueStep` (`adding(_:)`, `difference(to:)`,
plain-integer coding refusing values outside 0 … 11), `CellGrid` (row-major cells, south pairs row-major),
`RingTurns`, `PuzzleRules` (`moves(in:)`, `apply(_:to:) -> State?`, `isSolved(_:)`), `ProductSearch` with its prefix
test, and the Color Alchemy Spires kernel's commit-only outcome and snapshot undo.

- Q: Which wheel may drive a geared wheel? → A: Only a wheel with a smaller index (nearer the core) that is free or
  geared. A prefix of wheels 0 … k then fixes every offset in it from the free wheels in it, so the prefix judgement
  of FR-R03G0601-007 is exact, and a gear cycle cannot be written at all. Counterexample 3 (wheel 3 geared on wheel 1)
  keeps this form.
  - Rejected: drivers anywhere in the lock (a prefix would depend on wheels outside it, and the product search would
    need a separate cycle check).
- Q: Does a turn that opens the lock end the level, or only a commit? → A: Only a commit. After a turn the status
  stays `playing` and the judgement is available to read; a commit then sets `solved`, `blocked(reason)` or
  `failed(reason)` as decided at specify, the same commit-only outcome as Color Alchemy Spires.
  - Rejected: an automatic win on the opening turn (the "plan, then commit" shape and the 8-tick glow would differ
    from the other round-three kernels).
- Q: What happens when the last move of the budget is spent without opening the lock? → A: Nothing until the player
  acts: further turns are rejected with `budgetExhausted` and the `flashBudget` cue, undo, redo and restart still
  work, and a commit then gives `failed(.noMovesLeft)`.
  - Rejected: failing at once when the budget reaches zero (the player could not undo a last move to try again before
    committing).
- Q: What does restart do to the history? → A: Restart returns every wheel to its start offset and the moves spent to
  0, and is itself one undoable snapshot step: undo after restart returns to the offsets before it, and the redo list
  is cleared, as any new action clears it.
  - Rejected: restart clearing the undo history (a mistaken restart would lose the player's progress).
- Q: What does the puzzle state hold for geared wheels? → A: Every wheel's offset, the geared ones included, in wheel
  order with wheel 0 always 0; two settings that look the same have equal states because paintings are aperiodic, so
  the state count of a lock is at most S to the power of the number of free wheels.
  - Rejected: storing only free wheels' offsets (geared offsets would have to be rebuilt for every judgement and the
    readout hash would need the gear train).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned lock that loads the same everywhere (Priority: P1)

A level is stored as versioned data. It holds:

- the sector count S and the wheels, innermost first; each wheel has its painting (S hues), its kind (fixed, free or
  geared with driver and sign) and its starting offset;
- the pins (seam, spoke, δ);
- the move budget and the hold length (8).

Loading a level and reading back its canonical form gives the same bytes and the same fingerprint on every platform.

**Independent Test**: a fixed level round-trips through encode and decode byte for byte, and its fingerprint equals a
pinned value on the host and both simulators. A level with any field out of range is refused, and the refusal names
that field.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded, decoded and encoded again, **Then** the bytes are equal and the
   fingerprints match.
2. **Given** a level with a δ of 0 or 12, a painting with two equal neighbouring sectors (sector S − 1 next to sector
   0 included), a painting that a turn maps onto itself, a wheel 0 that is not fixed, a wheel geared on a fixed wheel,
   a gear cycle, a pin on seam W − 1, two pins on one seam place, or an unmet pin between two fixed wheels, **Then**
   loading is refused with a typed error and a reason code.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

Every input becomes a `GradientLocksmithAction`: turn wheel *w* by +1 or −1, undo, redo, restart or commit. Each
action carries a stable control id and the tick it was made on. An illegal action is rejected with a typed reason and
a visual cue, and the state is unchanged. The illegal cases are:

- an unknown control (a wheel outside the lock);
- the fixed core or another fixed wheel;
- a geared wheel (it has no handle; the cue points at its driver);
- a direction other than +1 or −1;
- an action after the level has ended;
- an action over budget;
- a stale tick.

**Independent Test**: a fixed script of actions produces a fixed sequence of states and rejections. Every rejected
action leaves the state fingerprint unchanged and gives the expected reason.

**Acceptance Scenarios**:

1. **Given** the certified fixture below at its start, **When** the player turns wheel 1 by +1, **Then** the turn is
   accepted, 1 move is spent and wheel 1's offset is 1.
2. **Given** counterexample 3's lock, **When** the player turns wheel 3 (geared on wheel 1), **Then** the action is
   rejected with `gearedWheel` and the cue names wheel 1; turning wheel 1 by +1 sets wheel 1 to 1 and wheel 3 to 5.
3. **Given** any lock, **When** the player turns wheel 0, **Then** the action is rejected with `fixedWheel`.
4. **Given** a budget of 14 moves with 14 spent, **When** the player turns a free wheel, **Then** the action is
   rejected with `budgetExhausted` and the cue `flashBudget`; the status stays `playing` until a commit. Undo, redo
   and restart still work.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The lock is open when every pin holds (outer hue = inner hue + δ on the shared hue ring) and every unpinned seam place
shows two different hues. A wheel's shown hue at a spoke is its painting read at (spoke − offset) mod S.

**Independent Test**: fixed boards are each judged against an independent evaluation in the test (every shown hue
recomputed from the painting with plain integer arithmetic, every pin re-checked modulo 12, every seam place re-checked
by brute force over all wheel pairs and spokes):

- one that is open;
- one with one pin a single hue step short;
- one with every pin satisfied but one unpinned seam place showing one hue on both sides (counterexample 1);
- one whose pin needs δ = 11 (a turn of −1 on the ring) across the wrap from hue 0 to hue 11;
- one where a geared wheel with sign −1 follows its driver, and one geared on a geared wheel (sign product);
- one where a wheel has turned S times (offset back to its start);
- one where a non-core fixed wheel supplies one side of a pin.

**Acceptance Scenarios**:

1. **Given** the level's witness offsets, **When** the player commits, **Then** the result is `solved` with every
   pin's state reported.
2. **Given** offsets that satisfy every pin but show hue 2 on both sides of seam 0 at spoke 1 (counterexample 1),
   **Then** the result is `blocked(.conflict(seam: 0, spoke: 1))`, never `solved`.

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

The level reports `failed` with a reason in two cases:

- a commit that does not open the lock when no moves remain;
- an impossible state certificate (no setting of the turnable wheels satisfies the pins and the exclusion), when the
  level carries one.

An action over budget is rejected, not failed. Undo restores the exact previous state, including the moves spent and
every geared wheel. Undo also works from `failed` and from `solved`. Restart returns to the level's start (every
start offset, 0 moves spent) as one undoable step; any new action, restart included, clears the redo list.

**Independent Test**: a scripted sequence reaches `failed`, then undo returns the exact earlier fingerprint, and
restart returns the start fingerprint. A failure never changes the stored level.

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the R03-F07 pipeline and its validator can generate and certify
Gradient Locksmith levels in R03-G06-02 and R03-G06-03.

- The moves are the turns of decision "Puzzle contract", always listed in the same order.
- The solved state is the win predicate.
- `rulesID` is `r03-g06-gradient-locksmith`.

**Independent Test**: on the certified fixture, `PuzzleValidator.certify` with the known 3-move witness reports
`valid`, with shortest length 3 and exactly one solved state.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-05)

`r03-g06-fx-small`: S = 4, three wheels, budget 6.

| Wheel | Kind | Painting (sector 0 … 3) | Start offset |
|---:|---|---|---:|
| 0 | fixed (core) | 0, 3, 6, 9 | 0 |
| 1 | free | 7, 5, 3, 6 | 0 |
| 2 | free | 11, 8, 3, 1 | 0 |

Pins: (seam 0, spoke 0, δ 6) and (seam 1, spoke 2, δ 6). At the start the lock is `blocked(.pinUnmet(seam: 0,
spoke: 0))` (wheel 1 shows 7 at spoke 0, not 0 + 6). Of all 16 settings exactly one opens the lock: offsets
(0, 1, 2), where wheel 1 shows 6, 7, 5, 3 and wheel 2 shows 3, 1, 11, 8. The fewest-move witness is
turn(1, +1), turn(2, +1), turn(2, +1) (3 moves). These 16 boards are the judgement digest's reachable set.

### Edge Cases

- **Hue wrap:** a pin's sum wraps modulo 12 through `HueStep.adding`; no hue leaves 0 … 11 and a δ of 11 is a turn of
  −1 on the colour wheel.
- **Turn wrap:** an offset wraps modulo S; S turns of +1 return a wheel to its offset and cost S moves; a turn of −1
  from offset 0 gives S − 1.
- **Gears:** a geared wheel follows its driver with sign σ and passes the turn on to its own followers (sign product
  along the chain); a turn of a free wheel is one move however many wheels it drags; undo restores every dragged
  wheel.
- **Fixed wheels:** they never turn, their pins and seams still count, and a pin or seam place between two fixed
  wheels is checked once on load (an unmet pin or a conflict there makes the lock unwinnable and is refused).
- **Exclusion is radial only:** the exclusion compares the two wheels of a seam at the same spoke; two sectors next to
  each other on one wheel never match by the painting rule, and diagonal places (wheel w at spoke p, wheel w + 1 at
  spoke p + 1) are never compared.
- **Handedness:** turns never reflect a painting; a pair of hues in the wrong order round a wheel cannot be fixed by
  turning (counterexample 2).
- **Already open:** a level whose start already opens the lock is refused on load (nothing to do); so is a level with
  no free wheel.
- **Too many elements:** more than 6 wheels, more than 12 sectors, more than 60 pins, a budget above 60, or a gear
  chain longer than 4 links is refused on load.
- **Stale actions:** an action whose tick is older than the last applied action is rejected (`staleTick`). Equal ticks
  are allowed (a drag of several steps arrives on one tick). Rejections are part of a replay and reproduce the same
  fingerprint and reason.
- **Ended level:** after `solved` or `failed` a turn or commit is rejected with `levelEnded`; undo, redo and restart
  still work (undo from `solved` returns to the offsets before the solving commit).
- **Near-similar hues (source numeric risk):** hues are steps of the ring, never blended, so two hues are either equal
  or at least one step apart; every hue has its colour-free glyph (`HueGlyph`) for later presentation, so a pin and an
  exclusion can be read without colour.
- **Fake additive mixing (source numeric risk):** the light at a seam never mixes the two wheels' colours; a seam place
  compares two integer hues, and a pin compares an exact relation, never an average.
- **Accessibility:** this kernel has no UI. Its status values, each pin ("seam 1, spoke 2: needs six steps; now
  four") and each wheel ("wheel 2, offset 3, geared on wheel 1 against it") are text-describable for later features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0601-001**: A level MUST be versioned, integer-only data holding the sector count, every wheel (painting,
  kind fixed, free or geared with driver and sign, starting offset), the pins (seam, spoke, δ), the move budget and the
  hold length (8), within the limits of the input schema.
- **FR-R03G0601-002**: A level's canonical encoding MUST be deterministic: sorted keys, LF line endings, integers only.
  Its fingerprint is the SHA-256 of that encoding (`StableHash`).
- **FR-R03G0601-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  reason code (`r3-g06.*`), naming the first bad field in a stated order, including every impossible state of the
  input schema.
- **FR-R03G0601-004**: Hue arithmetic and glyphs MUST come from the shared hue ring (`HueStep`, `HueGlyph`); the game
  MUST add no hue type, modulo-12 helper or glyph code of its own.
- **FR-R03G0601-005**: The lock face MUST be addressed through the shared `CellGrid` (rows = wheels with row 0 the
  core, columns = spokes): a spoke's radial line is its column cells, a seam place is a south pair, and the conflict
  order is the order of those pairs. The game MUST add no grid indexing or neighbour code of its own, and shorter-way
  wheel distances MUST come from `RingTurns`.
- **FR-R03G0601-006**: The shown hue of wheel w at spoke p MUST be `hues[w][(p − r_w) mod S]`. A turn of a free wheel
  by s ∈ {+1, −1} MUST add s to its offset and σ · s to every wheel geared on it, recursively along the gear chain,
  all modulo S; fixed wheels never change.
- **FR-R03G0601-007**: The win predicate MUST hold when every pin's outer hue equals its inner hue plus δ on the shared
  hue ring and every unpinned seam place shows two different hues. It depends only on the offsets and the level, never
  on the tick. A non-solving judgement names one reason, in the order of the decision "Reported reason". The
  judgement MUST also be evaluable on a prefix of wheels (wheels 0 … k with every pin and seam place among them) and
  return the first violated pin or seam place, so the shared product search can use it as its prefix test.
- **FR-R03G0601-008**: Actions MUST be normalized into `GradientLocksmithAction` (turn, undo, redo, restart, commit,
  with a control id and a tick) and validated in the order: level ended, stale tick, control id, wheel, wheel kind
  (fixed, geared), direction, budget. Rejection returns `ActionRejected(reason, cue)` and leaves the state unchanged.
  Undo and redo with nothing to undo or redo are rejected (`nothingToUndo`, `nothingToRedo`).
- **FR-R03G0601-009**: Play MUST provide undo and redo by snapshot (every offset and the moves spent included),
  restart as one undoable step, and the result states `playing`, `solved`, `blocked(reason)` and `failed(reason)`;
  only a commit leaves `playing`.
- **FR-R03G0601-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g06-gradient-locksmith`, moves of
  +1 and −1 per free wheel in wheel order, and solved equal to the win predicate. `PuzzleValidator.certify` MUST
  certify the fixed fixture `r03-g06-fx-small` with shortest length 3.
- **FR-R03G0601-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash (every spoke's hues, core outward, for every spoke in order) of a board, and a digest of the judgements
  of every reachable board of a small fixed level, MUST hash equal on the host and both simulators.
- **FR-R03G0601-012**:
  - The target `GradientLocksmithCore` and its tests MUST be added to `Packages/ExperiencesRound03`.
  - Its host tests MUST run in CI with the package's existing job.
  - No app target or scheme is added, and no existing target changes behaviour. The only VisualCore public
    addition is the game-free `DriveTree` (plan, corrected at plan time 2026-12-05), adopted by Moonlit Mechanism with
    every pin unchanged.

### Input schema (the stored level, proposal)

```text
schema: 1
id: "r03-g06-L001" (lowercase slug [a-z0-9-], 1…64 characters)
sectors: 3…12 (S, the same for every wheel)
wheels: 2…6 entries, innermost first, each
        { hues: [S entries 0…11] (sector 0 … S−1; neighbours differ, S−1 next to 0 included; aperiodic),
          kind: "fixed" | "free" | "geared", driver: smaller wheel index (only "geared"),
          sign: +1 | −1 (only "geared"),
          start: 0…S−1 (0 for "fixed") }
        wheel 0 is "fixed"; at least one "free" wheel
pins: [ { seam: 0…wheels−2, spoke: 0…S−1, delta: 1…11 } ] (1…60; sorted by seam, then spoke; one per place)
budget: 1…60 moves; hold: 8; certifiedImpossible: false (true only in negative fixtures)
```

Impossible states, each refused:

- a painting whose length is not S, a hue outside 0 … 11, two equal neighbouring sectors (sector S − 1 and sector 0
  included), or a painting that a turn of 1 … S − 1 steps maps onto itself;
- a wheel 0 that is not fixed, a fixed wheel with a start other than 0, a start outside 0 … S − 1, or no free wheel;
- a driver or sign on a wheel that is not geared, a driver outside the lock or equal to the wheel itself, a driver
  that is fixed (a jammed gear train), a driver not nearer the core than its wheel (which also rules out a gear
  cycle), or a gear chain longer than 4 links;
- a pin seam outside 0 … W − 2, a spoke outside 0 … S − 1, a δ of 0 or ≥ 12, two pins on one seam place, or pins out
  of order;
- an unmet pin or a conflicting unpinned seam place between two fixed wheels (an unwinnable lock);
- a level whose start already satisfies the win predicate;
- an encoding that is not canonical (decoding accepts only the canonical bytes, so a level's fingerprint always
  belongs to its content).

### Key Entities

- **Level**: id, sector count, wheels (painting, kind, driver, sign, start), pins, budget, hold.
- **State**: the level fingerprint, every wheel's offset, the moves spent, the last tick and the status.
- **Action**: the kind (turn, undo, redo, restart or commit), the wheel, the direction, the control, and the tick.
- **Rejection**: the reason and the cue.
- **Judgement**: every pin with its inner hue, outer hue and whether it holds, every conflicting seam place, and the
  reason reported when not solved.

## Success Criteria *(mandatory)*

- **SC-R03G0601-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0601-002**: At least 14 invalid-level cases are each refused with their reason code, at least one per
  bullet of "Impossible states".
- **SC-R03G0601-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection reason at least once. 100% of rejected actions leave the fingerprint unchanged.
- **SC-R03G0601-004**: The judgements of at least 8 fixed boards equal an independent evaluation in the test. They
  cover: open, a pin one step short, all pins lit with a seam conflict, a δ-11 wrap, a sign −1 gear, a geared-on-geared
  chain, a full turn of S steps and a non-core fixed wheel in a pin.
- **SC-R03G0601-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases, including undo from `failed`, undo from `solved` and undo of a turn that dragged a geared wheel.
- **SC-R03G0601-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 and one solved state on
  `r03-g06-fx-small` and on counterexample 3's lock, and rejects 1 witness that does not open the lock.
- **SC-R03G0601-007**: On counterexample 2's lock, an exhaustive `ProductSearch` over the 16 settings of its two free
  wheels, using the prefix judgement, finishes with 0 solutions and a refutation that `RefutationChecker` accepts; the
  readout hash and the judgement digest of `r03-g06-fx-small` (16 boards) are equal on 3 of 3 platforms.
- **SC-R03G0601-008**:
  - The new target's host tests run in CI.
  - The VisualCore API baseline changes only by the `DriveTree` lines (corrected at checklist 2026-12-05).
  - Every existing round-three game's tests and Moonlit Mechanism's tests and regression pass with every pin
    unchanged.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; the kernel has no random
  source, no wall clock and no shader (GLSL portability is first tested in R03-G06-04). The tick on each action is only
  checked for monotonicity. Replays are compared by the fingerprint after each action, and the readout hash and
  judgement digest prove that the platforms agree. A shuffled action list either reproduces the same offsets (turns
  commute) with the same fingerprint, or is rejected at its first stale tick; it never yields a different state for
  the same accepted turns.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue (`shakeWheel`,
  `lockWheel`, `showDriver(wheel)`, `flashBudget` or `none`) for later presentation.
  - `shakeWheel`: an unknown control (`unknownControl`, a wheel outside the lock) or a direction other than ±1
    (`badDirection`);
  - `lockWheel`: the core or another fixed wheel (`fixedWheel`);
  - `showDriver(wheel)`: a geared wheel (`gearedWheel`), naming the free or geared wheel that drives it;
  - `flashBudget`: an action over budget;
  - `none`: a stale tick, an ended level, nothing to undo and nothing to redo.
- **UI behaviour:** none in this feature. Wheels, seams, pins and status are presented in R03-G06-04 and later; the
  renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups, and its tori,
  glass polygons, light tubes and glow are code-only procedural art (no image, model or generated asset).
- **Limits:** 6 wheels of 12 sectors, 60 pins, budget 60, gear chains of at most 4 links. One judgement reads at most
  6 × 12 shown hues and checks at most 5 × 12 = 60 seam places, a few hundred integer steps. A turn touches at most
  6 offsets. With the core fixed, at most 5 wheels turn, so a lock has at most 12⁵ = 248,832 settings, inside the
  shared `FairnessBudget.maxNodes` (1,000,000) for the later solver. The judgement digest of FR-R03G0601-011
  enumerates every reachable board and is defined only for levels of at most 4,096 reachable boards, so its work is
  bounded too.

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-05; the tests repeat that check.

1. **Lit pins are not an open lock (exclusion).** S = 6; wheel 0 fixed with painting 0, 2, 4, 6, 8, 10; wheel 1 free
   with painting 1, 6, 2, 6, 7, 8, start 0; one pin (seam 0, spoke 0, δ 6). One turn of wheel 1 by −1 (offset 5)
   lights the pin (wheel 1 shows 6 at spoke 0), and a display that only glows pins shows success. But wheel 1 then
   shows 6, 2, 6, 7, 8, 1 against 0, 2, 4, 6, 8, 10: hue 2 at spoke 1 and hue 8 at spoke 4 on both sides. The kernel
   reports `blocked(.conflict(seam: 0, spoke: 1))`. The only open setting is offset 3 (wheel 1 shows 6, 7, 8, 1, 6,
   2; no conflict), three moves from the start.
2. **Each pin can be lit, never both (handedness; impossibility certificate).** S = 4; wheel 0 fixed 0, 3, 6, 9;
   wheel 1 free 5, 1, 7, 10; wheel 2 free 2, 4, 8, 11 (no pins on seam 1); pins (seam 0, spoke 0, δ 1) and (seam 0,
   spoke 1, δ 2), which need wheel 1 to show 1 then 5 at spokes 0 and 1. The first pin alone holds at offset 3, the
   second alone at offset 1, but wheel 1 carries 5 before 1, never 1 before 5, and a turn never reflects it. All four
   offsets of wheel 1 are refuted on seam 0 (offsets 0, 1, 2 by the first pin, offset 3 by the second), which covers
   all 16 settings. A level that keeps this lock must carry `certifiedImpossible: true`; committing on it gives
   `failed(.impossible)`.
3. **The gear defeats the greedy order.** S = 6; wheel 0 fixed 0, 2, 4, 6, 8, 10; wheel 1 free 10, 6, 9, 10, 0, 9;
   wheel 2 free 0, 1, 11, 8, 2, 10; wheel 3 geared on wheel 1 with sign −1, painting 4, 0, 11, 3, 5, 9; every start 0;
   pins (0, 0, δ 10), (1, 2, δ 2) and (2, 4, δ 10). At the start seams 0 and 1 already hold and only pin (2, 4) is
   unmet (wheel 2 shows 2 at spoke 4, wheel 3 shows 5, not 0). A greedy player who settles the seams from the core
   outward keeps wheel 1 and wheel 2 where they are and then cannot turn wheel 3: no turn of wheel 2 alone opens the
   lock. Were wheel 3 free, turning it to offset 3 would. The only open setting is wheel 1 at offset 3 (its other
   sector of hue 10 at spoke 0), which drags wheel 3 to offset 3: three turns of wheel 1 (either way), unique among
   the 36 reachable settings.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Gradient Locksmith rules. None
exists. It never adds a second hue ring, cell grid, ring arithmetic, puzzle contract, product search or fingerprint.
It is also rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the
differences that make that impossible are:

- **Color Alchemy Spires (R03-G05),** the previous chromatic-logic game: the player places and lifts discs from a
  limited tray onto plinths of a rectangular grid, beams run along rows and columns at heights and are turned by the
  δ of the disc at their height, and the exclusion forbids equal δ on orthogonal neighbours. Here nothing is placed or
  taken: every painting is fixed, the only verb is turning a whole wheel one sector, which moves S hues at once, gears
  couple wheels, there are no beams, trays, heights or stacks, the δ live in the lock's pins and are never chosen, and
  the exclusion compares shown hues across a seam, not transfers.
- **Prism Symphony (R03-G03),** the other chromatic-logic game: a turn there changes one prism's transfer δ through a
  sorted list, three voices travel fixed paths of prisms, and three-hue chords must sound at junctions. Here the player
  never changes a transfer; a turn changes which painted sector faces which spoke on every spoke at once, and there
  are no voices, paths or chords.
- **Colorfall Canyons (R02-G05):** colour flows down a terrain; here hues sit on concentric rings and are compared
  across seams.
- **Harmonic Helix, Ripple Clockwork and Harmonic Archipelago (R03-G01, G02, G04):** waves and timing in space
  (Ripple Clockwork's gears set wave phases and ratios); here the truth has no geometry beyond wheels, spokes and
  offsets modulo S.
- **Moonlit Mechanism (R02-G14):** one handle drives a single gear train whose blades cast a shadow pattern onto a
  wall lit from a height; here several free wheels each drive their own chain, nothing is cast or lit, and the truth
  is hue relations across seams. The two share only the game-free `DriveTree` (the chain walk), lifted into
  VisualCore at plan time.

`GradientLocksmithCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target.
- The VisualCore API baseline (unchanged) and documented-API checks pass.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `GradientLocksmithCore` and `GradientLocksmithCoreTests`
  added.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithLevel.swift`: the level, its encoding,
  validation and errors.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithLock.swift`: shown hues, turns with gear
  propagation, pins, the exclusion, the judgement and its prefix form.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPlay.swift`: actions, rejections, play, undo,
  redo and restart.
- `Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/GradientLocksmith/CoreTests/` (level, lock, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `.github/workflows/ci.yml`: unchanged unless the round-three host job filters by name.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G06 joins the five round-three
  games there. It is linked into the app only from R03-G06-10 as a candidate and integrated at X-R03-G06.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Hues are readable as numbers and as the shared glyphs; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they lifted or used, all committed and tested:
  Harmonic Archipelago (integrated at X-R03-G04; it lifted `RingTurns` at R03-G04-02 and `PuzzleSession` at
  R03-G04-08) and Color Alchemy Spires (R03-G05-01 … R03-G05-10 recorded; it lifted `CellGrid` at R03-G05-01,
  `BoundedStacks` and the product-search use at R03-G05-02 and `PuzzleExperienceCore` at R03-G05-08; its integration
  gate X-R03-G05 is the ledger's next gate and is not a prerequisite of this pure-logic feature).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 6428–7492: the design (sections 1–6, lines 6431–6503), the prompts
    (from line 6504), the level manifest (7245–7348), the acceptance scenarios (7349–7432) and the fault-injection
    matrix (7433–7485); assertion outline lines 27880–27909.
  - `docs/catalog/experience-catalog.json`: R03-G06 (golden seed `e367736dd077`).
  - Auto-Creator.md section 9.1, the R03-G06 card.
