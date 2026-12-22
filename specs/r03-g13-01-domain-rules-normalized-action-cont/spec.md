# Feature Specification: R03-G13-01 — Spectrum Garden: domain rules and normalized action contract

**Feature Branch**: `r03-g13-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G13-01 (migration ledger, game feature of experience R03-G13) · FR-R03G1301-###,
SC-R03G1301-###, T-R03G1301-###

**Input**: the archived R03-G13-01 `/speckit-specify` prompt (round3.md 5.13.7, line 13964), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Spectrum Garden ("Balance light wavelengths to make
responsive flowers bloom in a pattern").

Canonical overrides:

- **Packaging (ADR-0009).** Spectrum Garden is experience R03-G13 (`r03-g13.spectrum-garden`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module
    `Packages/ExperiencesRound03/SpectrumGarden` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `SpectrumGardenCore` (the thirteenth round-three core target) with
    its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G13 and its gate X-R03-G13.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G13`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed and a "spectral constraint grid config" index. The source caps solver depth per world (14, 18, … 50 moves)
  and the number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their
  solver are R03-G13-02 and R03-G13-03; this feature defines the state, actions and predicates those levels use.
- **Faster gates.** Started on 2026-12-22 while R03-G10-01, R03-G11-01 and R03-G12-01 wait on an owner step
  (Developer Tools access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates'
  open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-22; the kernel builds on them (proposal) and re-implements none of them.
  - **The hue ring** (`Packages/VisualCore/Sources/VisualCoreMath/HueRing.swift`): `HueStep` (a hue in Z₁₂ with
    `adding(_:)`, `difference(to:)`, `distance(to:)`, `glyph` and `name`) and `HueGlyph` (the secondary glyph code: a
    shape and a mark count per hue, so no hue is told by colour alone). A pane's transfer h → h + δ is
    `HueStep.adding(δ)`.
  - **Dial steps** (`VisualCoreMath/RingTurns.swift`): `RingTurns.stepped`, `wrapped` and `distance` for one turn of a
    lamp dial on the 12-step ring and the fewest steps between two hues.
  - **The garden grid** (`VisualCoreMath/CellGrid.swift`): `CellGrid` (rows, columns, row-major cell indices,
    orthogonal `neighbours(of:)` in a fixed order, `pairs`) and `CellPair` (an unordered pair of adjacent cells, here a
    lamp and a flower joined by a pane).
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G13-02 and R03-G13-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per turnable lamp, its value a
    hue, is the source's "constraint propagation + backtracking": a finished search with solution count 1 is the
    uniqueness proof and one with count 0 the impossibility certificate. This feature only makes the judgement usable
    as a prefix test (FR-R03G1301-007); the solver is R03-G13-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest; `SnapshotHistory` for
    undo and redo.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`) and `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`).
  - **Lifts (decided by the plan's copy check, research S1 and S2).** Two helpers a second game would copy are lifted
    into `VisualCoreMath` with `///` docs, tests and API baseline lines: `CellGrid.pairs(between:and:)` (the neighbour
    pairs with one cell in each of two sets, in `pairs` order; file `CellGrid+Pairs.swift`), which Color Alchemy
    Spires already writes by hand for one set, and `DialTurn` (one ±1 step of an indexed dial; file `DialTurn.swift`),
    the move four committed games each define for themselves. The light mix itself stays in the game.

## Product meaning

A Spectrum Garden level is a **garden**: a small rectangular grid of **beds** (2 … 6 rows and columns). Each bed is a
**lamp**, a **flower** or plain **soil**. Every lamp shines one **hue** h in Z₁₂ (the twelve steps of the colour wheel,
each also drawn with its glyph). Between every lamp and every orthogonally adjacent flower stands one glass **pane**
with a **transfer** δ (0 … 11): light of hue h leaves the pane with hue h + δ (mod 12).

A flower's **mix** is the sum, on the ring, of the light reaching it through its panes:
mix = Σ (h_lamp + δ_pane) (mod 12) over its adjacent lamps. Each flower has its own **bloom hue**; it **blooms**
exactly when its mix equals its bloom hue. The level's **pattern** marks some flowers: the level is solved when the
marked flowers bloom and every unmarked flower stays closed (the source's "unique-neighbour exclusion": a flower that
should stay dark is a real constraint, not a don't-care).

The player turns **lamp dials** one hue step at a time (+1 or −1 around the ring). Some lamps are **pinned** and never
turn. Every step spends one move of the level's budget. Everything is an integer computed on the CPU only; the
renderer later draws the petals opening, the light tubes from lamps to flowers and the bloom glow.

### Decisions recorded at specify (autonomous, owner delegation)

1. **Additive mixing on the ring.** A flower's mix is the sum of its incoming hues mod 12, each already moved by its
   pane. It is neither an average, nor a maximum, nor the nearest lamp's hue: the source's numeric risk "fake additive
   mixing rules" is answered by one exact integer rule (counterexample 3 shows the wrap).
2. **One pane per lamp–flower pair.** Every orthogonally adjacent lamp–flower pair has exactly one pane, stored in
   `CellGrid.pairs` order. Lamps and flowers never touch through soil or diagonally; two lamps or two flowers next to
   each other share no pane. Only the sum of a flower's panes changes its mix (clarification 4); the panes stay
   separate because each is drawn and read on its own.
3. **The move is one dial step.** A move turns one unpinned lamp by +1 or −1 (wrapping 11 ↔ 0). Turning by more is a
   sequence of moves; there is no "set hue" action.
4. **Exclusion is enforced.** An unmarked flower that blooms fails the level as surely as a marked flower that stays
   closed (counterexample 2).
5. **Failure.** A commit that does not solve reports `mismatched` with the marked flowers that stay closed (`closed`)
   and the unmarked flowers that bloom (`stray`), each sorted by square. A level marked `certifiedImpossible`
   reports `impossible`. Over budget, turns are refused before they change anything.
6. **The 8-tick hold.** The source asks that the solved state hold for 8 fixed ticks. The truth here is a static
   setting of the dials, so a solved setting holds for every tick by construction; the outcome is decided at commit
   (as in R03-G07 … R03-G12). The opening petals are presentation only (R03-G13-04 and later).
7. **Solutions are counted per setting.** A setting is the hue of every lamp. A level is unique when exactly one
   setting solves; every setting of the turnable lamps is reachable, so reachable and possible settings agree.
8. **Bounds.** A level has at most 5 turnable lamps (12⁵ = 248,832 settings, inside the shared
   `FairnessBudget.maxNodes`); more are refused at load. A level whose start already solves is refused: it would need
   no move.

## Clarifications

### Session 2026-12-22

Five questions, each resolved autonomously under the owner's standing delegation with the recommended option and
checked against committed code or an enumeration of every setting (the independent model of the specify step).

- Q: Must an unmarked flower stay closed, or is it a don't-care that may bloom or not? → A: It must stay closed
  (decision 4; a blooming unmarked flower is `stray`). Rejected alternative: don't-care. On the fixture both rules give
  the one solution, but counterexample 2 would then solve in 12 of its 144 settings instead of 0, and the source's
  "unique-neighbour exclusion" and the closed-flower symbol of the readout would mean nothing.
- Q: Is a flower's mix the sum of its incoming hues mod 12, their average, or a sum without wrapping? → A: The sum mod
  12 (decision 1). Rejected alternatives: the average (rounded down) and the unwrapped sum. On counterexample 3 the
  three rules solve 12, 19 and 5 of the 144 settings: the average makes 7 + 9 look like 8 and opens the flower for
  settings whose ring sum is not 4, and the unwrapped sum leaves the hue ring for numbers up to 88 that no glyph shows.
  Only the ring sum is an exact operation of `HueStep` and the source's "edge transfer" algebra.
- Q: Does a move turn a lamp one hue step, or set it to any hue at once? → A: One step, +1 or −1 (decision 3). Rejected
  alternative: set any hue in one move. The fixture's shortest witness would fall from 5 steps to 2 moves, the budget
  would count lamps touched instead of light moved, and the dial (`RingTurns.stepped`) would become a picker; the
  source's per-world solver depth caps (14 … 50 moves) assume a fine-grained move.
- Q: Do the transfers sit on each lamp–flower pane, on each lamp (a lens) or on each flower? → A: On each pane, one per
  adjacent lamp–flower pair (decision 2). Rejected alternatives: one lens per lamp (every flower it feeds gets the same
  shift; on the fixture that gives other flower offsets but also one solution) and one offset per flower. The
  per-flower form is algebraically the pane form summed: a flower's mix is the sum of its lamp hues plus the sum of its
  panes (on the fixture 11, 3, 10 and 2 for r0c1, r1c0, r1c2 and r2c1), so the solver may use that constant, but the
  panes are kept because each light tube is drawn and read with its own shift and the source names an edge transfer.
- Q: Does light reach a flower diagonally, or across soil to a farther bed? → A: No: only through a pane between
  orthogonal neighbours (decision 2). Rejected alternatives: diagonal light and light across soil. On the fixture and
  all three counterexamples every diagonal neighbour of a flower is another flower, a lamp of a different flower or
  soil with nothing beyond, so no count changes; but diagonal panes would double the pane list and make "adjacent" mean
  something else than for the shared grid's pairs.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned garden that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G13-03) writes a garden as small integer data. It loads into the
same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** a level with 7 rows, a bed that is both lamp and flower, a flower with no adjacent lamp, a lamp hue 12,
   every lamp pinned, a bloom hue −1, an empty pattern, a pane count that does not match the lamp–flower pairs, budget
   0, six turnable lamps or a start that already solves, **When** it is loaded, **Then** it is refused with the
   matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player turns a lamp dial, undoes, redoes, restarts or commits. Every input becomes one normalized action; an illegal
one is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G13-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an unpinned lamp of hue 11, **When** the player turns it +1, **Then** its hue is 0 and one move is spent;
   turning it −1 brings it back to 11.
2. **Given** a pinned lamp, **When** the player turns it, **Then** the action is refused (`pinnedLamp`) with a lock
   cue and the fingerprint is unchanged.
3. **Given** a flower, a soil bed or an id outside the garden, **When** the player turns it, **Then** the action is
   refused (`unknownLamp`) with a shake cue; a direction other than +1 or −1 is refused (`badDirection`).
4. **Given** a budget of 9 with 9 moves spent, **When** the player turns any lamp, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when every marked flower blooms and every unmarked flower stays closed. A garden with all the
right flowers open and one extra flower open is never "close enough".

**Why this priority**: the product promise is that the open petals mean the real state.

**Independent Test**: judge at least 8 fixed gardens and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** a garden where the marked flower blooms but an unmarked flower lit by the same lamps blooms too, **When**
   the player commits, **Then** the outcome is `mismatched` with that flower as stray (counterexample 2).
3. **Given** two lamps whose hues sum past 11, **When** the mix is computed, **Then** it wraps on the ring
   (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees which flowers are wrong, can undo, redo or restart, and the
state after undo is exactly the earlier one.

**Why this priority**: trust; the source requires pause, undo and retry always.

**Independent Test**: undo and restart restore the exact earlier fingerprints for a fixed set of at least 10 cases.

**Acceptance Scenarios**:

1. **Given** three accepted turns, **When** the player undoes three times, **Then** the fingerprint equals the start's
   and redo replays them.
2. **Given** a solved commit, **When** the player tries another turn, **Then** it is refused (`levelEnded`).

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the shared validator certifies a level's shortest solution and
the shared product search proves uniqueness or impossibility.

**Why this priority**: R03-G13-02 and R03-G13-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 5 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-22)

`r03-g13-fx-small`: 3 × 3 garden, budget 9. Beds are numbered row-major 0 … 8 and named `r<row>c<column>`. Lamps on
the corners and the centre (squares 0, 2, 4, 6, 8), flowers on the edges (1, 3, 5, 7); no soil. Pinned lamps: 4 and 8
(r1c1, r2c2), so the turnable lamps are 0, 2 and 6.

    L  F  L        lamp hues at the start: r0c0 10, r0c2 2, r1c1 1, r2c0 7, r2c2 5
    F  L  F        bloom hues: r0c1 1, r1c0 5, r1c2 4, r2c1 3
    L  F  L        pattern (must bloom): r0c1, r1c2, r2c1; r1c0 must stay closed

The 12 panes, in `CellGrid.pairs` order (0–1, 0–3, 1–2, 1–4, 2–5, 3–4, 3–6, 4–5, 4–7, 5–8, 6–7, 7–8), have the
transfers 5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3. At the start the mixes are r0c1 0, r1c0 9, r1c2 6 and r2c1 3: r2c1
blooms, r0c1 and r1c2 stay closed, so a commit reports `mismatched(closed: [1, 5], stray: [])`.

The three turnable lamps give 12³ = 1,728 settings, all reachable by dial steps, and exactly one solves: r0c0 1,
r0c2 0, r2c0 7 (pinned r1c1 1 and r2c2 5 unchanged), with mixes 1, 0, 4 and 3 (r1c0 stays closed at 0 against its
bloom hue 5). The fewest-move witness is 5 steps (r0c0 three steps +1, r0c2 two steps −1), reached by 10 shortest
sequences (the orders of those steps). The farthest setting is 18 steps from the start. Over the 1,728 settings the
outcomes are: solved 1; one flower wrong 30 (all of them a marked flower closed), two wrong 336, three wrong 1,250
and all four wrong 111. The tests pin the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A turn of +1 on hue 11 gives 0, and −1 on hue 0 gives 11 (`RingTurns.stepped`).
- A flower with one lamp blooms for exactly one hue of that lamp; a flower fed by two turnable lamps blooms for 12 of
  their 144 settings, so uniqueness comes from the whole pattern, never from one flower.
- An unmarked flower whose mix is forced equal to its bloom hue by a marked flower with the same lamps makes the level
  unsolvable (counterexample 2); the level must then carry `certifiedImpossible: true`.
- A lamp with no adjacent flower, or a flower with no adjacent lamp, is refused at load (`isolated`): it could never
  matter or never bloom.
- A level whose start already solves is refused (`startSolved`).
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with
  cue `none`.
- A level whose every setting fails must carry `certifiedImpossible: true`; committing then reports `impossible`.
- With the budget spent, commit, undo, redo and restart still work; only turns are refused.
- Restart at the start with no moves spent is still accepted as one undoable step (it changes nothing but the history
  and clears redo); a commit repeated without a change returns the same judgement.
- No floating-point value exists in the kernel; a mix is built term by term with `HueStep.adding`, so every
  intermediate stays in 0 … 11 and integer overflow is impossible.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1301-001**: A level MUST be versioned, integer-only data holding the garden size (2 … 6 rows and columns),
  the lamp and flower beds, one hue 0 … 11 per lamp, the pinned lamps, one bloom hue 0 … 11 per flower, the pattern
  (the flowers that must bloom, at least one), one transfer 0 … 11 per lamp–flower pane, the budget (1 … 60) and the
  `certifiedImpossible` flag; every lamp and every flower MUST have at least one pane, and 1 … 5 lamps MUST be
  turnable.
- **FR-R03G1301-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1301-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g13.<code>` per case: `version`, `id`, `size`, `beds`, `isolated`, `hue`, `pinned`, `bloom`,
  `pattern`, `pane`, `budget`, `arrangements` and `startSolved` (13 codes; the plan's data model gives the rule of
  each). The id check MUST use `CurriculumText.isSlug`.
- **FR-R03G1301-004**: The garden and its panes MUST come from the shared `CellGrid` (row-major beds, its neighbour and
  pair order) and every hue step from the shared `HueStep` and `RingTurns`; no second grid or hue arithmetic is
  written.
- **FR-R03G1301-005**: The mix MUST follow decision 1 exactly: for each flower, the sum mod 12 of (lamp hue + pane
  transfer) over its adjacent lamps; a flower blooms exactly when its mix equals its bloom hue.
- **FR-R03G1301-006**: The readout MUST give every bed's role (lamp, flower or soil); each lamp's hue, glyph and
  whether it is pinned; each flower's bloom hue, mix, glyphs of both, whether it is marked and whether it blooms; and
  each pane's lamp, flower and transfer. It MUST equal an independent evaluation written in the tests.
- **FR-R03G1301-007**: The win predicate MUST hold exactly when every marked flower blooms and no unmarked flower
  blooms; it depends only on the setting. A prefix form MUST judge a partial setting given as the hues of the turnable
  lamps decided so far (in row-major order): constraint 0 refutes a prefix in which a marked flower whose lamps are
  all decided (pinned or in the prefix) does not bloom; constraint 1 refutes a prefix in which an unmarked flower whose
  lamps are all decided blooms; a flower with an undecided lamp is never judged. A prefix that could still be
  completed into a solution is never refuted.
- **FR-R03G1301-008**: Actions MUST be normalized into `SpectrumGardenAction` (turn, undo, redo, restart, commit)
  with stable bed ids (`r<row>c<column>`, canonical: no sign, no leading zero), a direction (+1 or −1) for a turn and
  a tick; rejections MUST carry a reason and a cue and leave the state unchanged. A turn is never refused for what the
  garden then shows; the garden is judged at commit only.
- **FR-R03G1301-009**: Play MUST provide undo and redo by snapshot (every lamp's hue and the moves spent), an undoable
  restart to the level's start that resets the moves to 0, and a budget check before any turn only; every accepted
  turn and every restart clears the redo stack; a failed commit MUST leave play open, and a solved commit MUST end
  it.
- **FR-R03G1301-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g13-spectrum-garden`, moves (the
  shared `DialTurn`, control = the lamp's bed) as the turns the level allows (each turnable lamp in row-major order,
  +1 before −1), and the outcome of decision 5.
- **FR-R03G1301-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable settings of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G1301-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `rows`, `columns` | integer | 2 … 6 each |
| `lamps` | array | sorted, distinct beds of the garden, at least one |
| `flowers` | array | sorted, distinct beds, at least one, none of them a lamp |
| `lampHues` | array | one hue 0 … 11 per lamp, in the order of `lamps` |
| `pinned` | array | sorted, distinct lamps; at least one lamp and at most five lamps not pinned |
| `blooms` | array | one bloom hue 0 … 11 per flower, in the order of `flowers` |
| `pattern` | array | sorted, distinct flowers that must bloom, at least one |
| `panes` | array | one transfer 0 … 11 per orthogonally adjacent lamp–flower pair, in `CellGrid.pairs` order |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which fails (see below) |

Every lamp and every flower has at least one pane (`isolated`). The settings of the turnable lamps number 12^m for m
turnable lamps, at most 248,832 (`arrangements` refuses m = 0 or m > 5). A level whose start setting already solves is
refused (`startSolved`). The refutation behind `certifiedImpossible` is proven by the solver and compiler (R03-G13-02,
03).

### Key Entities

- **Level**: the stored garden above.
- **Setting**: the hue of every lamp.
- **Readout**: each bed's role, each lamp's hue and pin, each flower's bloom hue, mix, mark and bloom, each pane.
- **Judgement**: solved, or `mismatched` (the marked flowers that stay closed and the unmarked flowers that bloom), or
  impossible.
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1301-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1301-002**: At least 13 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1301-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1301-004**: The readouts and judgements of at least 8 fixed gardens equal an independent evaluation in the
  test, including a stray flower, a wrapped mix and a full solution.
- **SC-R03G1301-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1301-006**: `PuzzleValidator.certify` reports `valid` with shortest 5 and one solved setting on the
  certified fixture.
- **SC-R03G1301-007**: On counterexample 1, an exhaustive `ProductSearch` over its turnable lamps finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1301-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting with the same fingerprint or is
  rejected at its first stale tick or first refused turn. The fingerprint of play covers the setting, the moves spent
  and the outcome but not the last tick, so the same accepted actions on different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown lamp,
  bad direction, pinned lamp, budget exhausted; undo and redo with an empty list are refused as nothing to undo or
  redo.
  - `shakeLamp`: an unknown lamp (`unknownLamp`: an id that is not a canonical `r<row>c<column>` of a lamp bed) or a
    direction other than +1 or −1 (`badDirection`);
  - `lockLamp`: a pinned lamp (`pinnedLamp`);
  - `flashBudget`: a turn over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The petals, lamps, panes, light tubes and bloom glow are presented from
  R03-G13-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer there, never mockups,
  and its petal geometry, GLSL hue transforms, procedural glass panes, spline light tubes and glow are code-only
  procedural art (no image, model or generated asset). Every hue is also shown by its `HueGlyph`, and every flower's
  mark (must bloom or must stay closed) by a symbol, so colour is never required; near-similar hues are told apart by
  their glyphs.
- **Limits:** 6 × 6 garden (36 beds), at most 5 turnable lamps (248,832 settings), budget 60, at most 4 panes per
  flower. One judgement sums at most 4 terms per flower over at most 35 flowers. The judgement digest is defined only
  for levels of at most 4,096 reachable settings (at most 3 turnable lamps).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-22; the tests repeat that check.

1. **Twin flowers that ask for different light (impossibility certificate).** `r03-g13-cx-twins`: 2 × 2 garden,
   lamps r0c0 and r1c1 (both turnable, hues 3 and 8), flowers r0c1 (bloom 6) and r1c0 (bloom 2), both marked; panes
   0–1 1, 0–2 0, 1–3 4, 2–3 0. Both flowers see the same two lamps, so their mixes differ by a constant: r0c1 needs
   lamp sum 1, r1c0 needs lamp sum 2. All 144 settings fail (the start reports `mismatched(closed: [1, 2], stray:
   [])`); the level must carry `certifiedImpossible: true`, and an exhaustive search finds 0 solutions.
2. **The pattern the light cannot separate (exclusion).** `r03-g13-cx-shadow`: the same garden and panes, but r1c0
   has bloom hue 1 and is unmarked. Whenever r0c1 blooms (lamp sum 1), r1c0's mix is 1 too and it blooms as a stray.
   Of the 144 settings, 12 open both flowers (`mismatched(closed: [], stray: [2])`) and 132 leave r0c1 closed; none
   solves. A check that only asked "do the marked flowers bloom" would call those 12 solved.
3. **The mix wraps, and one flower is not a unique puzzle.** `r03-g13-cx-wrap`: 2 × 2 garden, lamps r0c0 and r1c1
   (turnable, start hues 7 and 8), one flower r0c1 (bloom 4, marked), soil at r1c0; both panes have transfer 0. The
   setting 7 + 9 = 16 blooms the flower because 16 mod 12 = 4: a mix that did not wrap, or an average of the two hues
   (8), would refuse it. The start (7 + 8 = 3) reports `mismatched(closed: [1], stray: [])`; one step (r1c1 +1)
   solves (so does r0c0 +1); and 12 of the 144 settings solve, so `PuzzleValidator` reports more than one solved state
   (its count saturates at 2) and the level cannot ship as a unique puzzle.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Spectrum Garden rules. None exists.
It never adds a second hue ring, grid, puzzle contract, product search, canonical encoding or fingerprint. It is also
rejected if the plan finds that its levels can be expressed unchanged as levels of an existing game; the differences
that make that impossible are:

- **Prism Symphony (R03-G03):** three hue waveforms combined into a target chord; the state is which hues sound, and
  there is no garden of flowers each summing its own neighbours.
- **Color Alchemy Spires (R03-G05):** stacked towers transform one incoming beam's hue along a fixed path to a target
  spectrum; one beam, one path. Here many lamps feed many flowers at once and each flower sums its own neighbours.
- **Gradient Locksmith (R03-G06):** rotating hue wheels until pinned seams satisfy outer = inner + δ pairwise and
  unpinned seams differ; each constraint joins exactly two wheels and nothing is summed. Here a flower sums up to four
  lamps, and a dark flower is a constraint.
- **Phase Prism (R03-G08):** light packets through quarter-turn couplers with exact amplitudes; no hue ring.
- **Neon Mosaic Route (R03-G12):** a single colour wave through every square, built by swapping tiles; here nothing
  moves and no path exists: lamps turn and flowers sum.
- **Round two (Hue Compass R02-G04, Colorfall Canyons R02-G05):** a hidden hue target found by compass probes, and
  dye fractions routed by carved sluices; neither has lamps, panes or a summed mix.

`SpectrumGardenCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `SpectrumGarden`).
- The VisualCore API baseline (only the `CellGrid.pairs(between:and:)` and `DialTurn` lines added) and the
  documented-API checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `SpectrumGardenCore` and `SpectrumGardenCoreTests` added.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenLight.swift`: settings, the mix, the readout, the
  judgement and its prefix form.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/SpectrumGarden/CoreTests/` (level, light, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/CellGrid+Pairs.swift` and `DialTurn.swift`, their tests
  `CellGridPairsBetweenTests` and `DialTurnTests`, and their API baseline lines in
  `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `SpectrumGarden`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G13 joins the twelve
  round-three games there. It is linked into the app only from R03-G13-10 as a candidate and integrated at X-R03-G13.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Hues are readable as names and glyphs and beds as row and column numbers; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used or lifted, all committed and tested:
  Sinewave Sculptor (R03-G11-01, its core and the lifted `GridBox2` and `CyclicOrder` committed with 65 + 15 host
  tests passing; its record waits on the simulator checks) and Neon Mosaic Route (R03-G12-01, its core and the lifted
  `TileArrangements` and `CellGrid.isConnected` committed with 59 + 9 host tests passing; its record waits on the
  simulator checks), whose play, rejection, prefix and pinning shapes this kernel follows.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 13883–14947: the design (sections 1–6, lines 13883–13958), the
    prompts (from line 13959), the level manifest (14700–14803), the acceptance scenarios (14804–14887) and the
    cross-model and fault matrix (14888–14940); assertion outline lines 28090–28119.
  - `docs/catalog/experience-catalog.json`: R03-G13 (golden seed `599996756323`).
  - Auto-Creator.md section 9.1, the R03-G13 card.
