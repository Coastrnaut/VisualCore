# Feature Specification: R03-G16-01 — Color Vaults: domain rules and normalized action contract

**Feature Branch**: `r03-g16-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-23

**Status**: Draft

**Ledger gate**: R03-G16-01 (migration ledger, game feature of experience R03-G16) · FR-R03G1601-###,
SC-R03G1601-###, T-R03G1601-###

**Input**: the archived R03-G16-01 `/speckit-specify` prompt (round3.md 5.16.7, line 17159), with the canonical
overrides of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal
move failures and win predicates; no renderer-owned truth" for Color Vaults ("Route light through nested chambers with
subtractive filter gates").

Canonical overrides:

- **Packaging (ADR-0009).** Color Vaults is experience R03-G16 (`r03-g16.color-vaults`, premium) inside the one
  VisualCore app.
  - The source's per-game app and core package become the experience module `Packages/ExperiencesRound03/ColorVaults`
    in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `ColorVaultsCore` (the sixteenth round-three core target) with its
    tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G16 and its gate X-R03-G16.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's price ($2.99) and "no IAP" are superseded. Entitlement comes from the shared purchase controller
    (premium, UA-F08).
- **Superseded parts of the source prompt.** The price, "no IAP", the Round 3 lock and the per-round device campaign
  are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic); any later device
  observation of this kernel is tagged for after ImplementationLock-100. **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G16`): 10 worlds of 10 levels, tiers 1 … 10, each with
  a seed. The source caps solver depth per world (14, 18, … 50 moves) and the number of distinct controls per world
  (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their solver are R03-G16-02 and R03-G16-03; this
  feature defines the state, actions and predicates those levels use.
- **The source's generic predicates.** The win predicate reads "satisfy a target spectral pattern subject to
  unique-neighbor exclusion constraints … held for 5 fixed ticks"; the failure predicate names "budget overrun,
  impossible state certificate, invalid component collisions". Here the spectral pattern is the hue or darkness each
  marked chamber must show, the unique-neighbour exclusion is that no two lit chambers sharing a wall show one hue, and
  the invalid collision is such a clash (decisions 3 … 6).
- **Faster gates.** Started on 2026-12-23 while R03-G10-01 … R03-G15-01 wait on an owner step (Developer Tools
  access, their simulator checks) and R03-G09-10 on hosted CI. Nothing here depends on those gates' open tasks.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** Every piece named here was
  read in committed code on 2026-12-23; the kernel builds on them (proposal) and re-implements none of them.
  - **The hue ring** (`Packages/VisualCore/Sources/VisualCoreMath/HueRing.swift`): `HueStep` is a hue of Z₁₂ with
    `init(wrapping:)`, `adding(_:)` ((h + δ) mod 12 for any integer δ, the source's edge transfer h_next = (h + δ) mod
    12), `difference(to:)` and `distance(to:)`; `HueGlyph` is its colour-free glyph (shape and marks, injective over the
    ring) and `HueStep.name` its spoken name: the source's "secondary glyph code".
  - **Nested turning** (`VisualCoreMath/DriveTree.swift`): `DriveTree` holds a forest of up to 64 nodes by their
    parents with a sign each; `followers(of:)` lists every node below a node, and `turned(_:node:by:moduli:)` moves a
    node and every follower by the same number of steps, each reduced on its own ring.
  - **Dial steps** (`VisualCoreMath/RingTurns.swift`, `VisualCoreMath/DialTurn.swift`): `RingTurns.stepped` for one
    turn of a gate's dial on the 12-step ring, `RingTurns.distance` for the fewest steps, and the shared `DialTurn`
    (one ±1 step of an indexed dial) as the move.
  - **Puzzle contract and certification** (`Packages/VisualCore/Sources/VisualCoreSimulation/`): `PuzzleRules`
    (with `PuzzleCertificate`, `PuzzleVerdict` and `FairnessBudget`), `PuzzleValidator`, `LevelPipeline` and
    `LevelWitness`, so R03-G16-02 and R03-G16-03 can certify levels and witnesses.
  - **Product search and refutation** (`VisualCoreSimulation/ProductRefutation.swift`): `ProductSearch`,
    `ProductRefutation`, `ProductSearchOutcome` and `RefutationChecker`. One variable per turnable gate, its value one
    of the gate's 12 shifts, with numbered constraints that refute a partial assignment as soon as a chamber is decided,
    is the source's "constraint propagation + backtracking": a finished search with solution count 1 is the uniqueness
    proof and one with count 0 the impossibility certificate. This feature only makes the judgement usable as a
    constraint test (FR-R03G1601-007); the solver is R03-G16-02.
  - **Canonical encoding and fingerprints**: `CanonicalJSON` (`VisualCoreSimulation/CanonicalJSON.swift`),
    `StableHash` (`VisualCoreMath/StableHash.swift`), `CurriculumText.isSlug(_:maxLength:)`
    (`VisualCoreSimulation/CurriculumText.swift`), `ReasonCodedError` (`VisualCoreSimulation/ReasonCodedError.swift`)
    and `ReachableDigest` (`VisualCoreMath/ReachableDigest.swift`) for the judgement digest; `SnapshotHistory` for
    undo and redo.
  - **Later consumers, named so this feature's shapes fit them unchanged:** `TraceableAction`
    (`VisualCoreSimulation/KeptSolutions.swift`), `PuzzleSession`, `PuzzleSessionGame`, `PuzzleMoveResult` and
    `PuzzleEnd` (`VisualCoreExperience/PuzzleSession.swift`) and `PuzzleExperienceCore`
    (`VisualCoreExperience/PuzzleExperienceCore.swift`).
  - **Lifts (decided at plan, research S1 and S2; proposal until built).** No shared function tests whether a hue lies
    on an arc of the ring (a gate's absorbed band), and no shared function lists the neighbour pairs of a tree (parent
    and child, siblings). The plan's copy check of the fifteen round-three cores and VisualCore found no copy of
    either; both are lifted as `HueStep.isOnArc(from:width:)` (`VisualCoreMath/HueStep+Arc.swift`) and
    `DriveTree.adjacentPairs()` (`VisualCoreMath/DriveTree+Adjacency.swift`), each with `///` docs, its own tests and
    its lines in the API baseline.

## Product meaning

A Color Vaults level is a **vault**: a tree of **chambers** (2 … 12), drawn as faceted glass rooms nested inside one
another with a pool of light in each. Chamber 0 is the **outer vault**; it holds the **source light** of a fixed hue s
(0 … 11 on the 12-step hue ring). Every other chamber hangs inside its **parent** (an earlier chamber), at most 3
levels deep and with at most 3 chambers inside any one chamber.

Every inner chamber is entered through one **gate** from its parent. A gate has two parts:

- its **glass** shifts the hue by δ (0 … 11): the chamber's hue is h = (h_parent + δ) mod 12;
- its **filter** is subtractive: it absorbs an arc of hues, from a start a (0 … 11) over a width w (0 … 6; 0 is clear
  glass). If the shifted hue lies on that arc ((h − a) mod 12 < w), the chamber is **dark**, and so is every chamber
  nested inside it.

A chamber is **lit** when its own filter and every filter on the way from the outer vault let its light through. Some
chambers carry a **target**: a hue to show (drawn with its colour-free glyph) or **dark**. The player turns **gate
dials**: one step of a gate's glass (+1 or −1, wrapping 11 ↔ 0). Turning one gate recolours its chamber and every lit
chamber nested behind it at once, since their hues are all reached through it. Some gates are **pinned** and never
turn; the filters never turn. Every step spends one move of the level's budget.

The vault is **solved** when every hue target is lit with its hue, every dark target is dark, and the
**unique-neighbour exclusion** holds: no two lit chambers that share a wall (a chamber and its parent, or two chambers
inside the same parent) show the same hue. Everything is an integer computed on the CPU only; the renderer later
draws the glass rooms, the pools and the light tubes between them.

### Decisions recorded at specify (autonomous, owner delegation)

1. **An exact hue ring.** A hue is a step of Z₁₂, never a colour mixed in floating point; the source's "fake additive
   mixing rules" risk is excluded because no two lights ever mix: each chamber holds exactly one light, reached along
   one path.
2. **Nested transfer.** A chamber's hue is the source hue plus the shifts of every gate on its path, mod 12; one turn
   of a gate therefore shifts its whole nested subtree (the shared `DriveTree` turning).
3. **Subtractive filters darken subtrees.** A filter absorbs the hues of its arc; a dark chamber passes no light, so
   every chamber nested in it is dark whatever its own gates. Filters never turn and never shift a hue.
4. **Exclusion among lit neighbours only.** Two chambers share a wall when one is the other's parent or both have the
   same parent. Only two **lit** neighbours of equal hue clash; a dark chamber clashes with nothing. The outer vault is
   always lit and takes part.
5. **Failure.** A commit that does not solve reports `unmatched` with the hue-target chambers that are dark or show
   another hue (`astray`), the dark-target chambers that are lit (`leaks`) and the clashing pairs (`clashes`, each
   pair as lower-higher, sorted). A level marked `certifiedImpossible` reports `impossible`. Over budget, turns are
   refused before they change anything.
6. **The 5-tick hold.** The source asks that the solved state hold for 5 fixed ticks. The truth here is a static
   setting of the gates and the pools are a function of it, so a solved setting holds for every tick by construction;
   the outcome is decided at commit (as in R03-G07 … R03-G15). The light flowing through the tubes is presentation
   only (R03-G16-04 and later).
7. **Settings.** A setting is the shift of every gate. Every turnable gate takes all 12 shifts, so 12^m settings for m
   turnable gates, all reachable by dial steps. A shift that leaves a chamber dark is still a distinct setting.
8. **Bounds.** A level has 2 … 12 chambers, 1 … 4 turnable gates (12⁴ = 20,736 settings, inside the shared
   `FairnessBudget.maxNodes`) and at least one target; the outer vault carries none. A level whose start already
   solves is refused: it would need no move.

## Clarifications

### Session 2026-12-23

Five questions resolved autonomously under the owner's delegation with the recommended option, each checked by the
independent enumeration of every setting of the fixture (1,728) and the three counterexamples (12 each).

- Q: Do two dark neighbours of equal hue clash under the unique-neighbour exclusion? → A: No; only lit chambers
  clash (decision 4). Rejected: every pair of equal hue clashes. Check: on the fixture the alternative changes the
  reported clashes of 120 settings but no verdict; dark chambers show no hue to the player, so a clash between them
  could not be seen or fixed.
- Q: Does the outer vault count as a neighbour of the chambers inside it? → A: Yes, it is always lit and shares a wall
  with each of its children. Rejected: exclusion among inner chambers only. Check: without it counterexample 1 would
  be solved at shift 0, 1 step from the start; with it every setting fails and the level is certified impossible.
- Q: Do two chambers inside the same parent share a wall, or only a chamber and its parent? → A: Siblings share a wall
  too (the source's unique-neighbour exclusion covers every adjacent pair). Rejected: parent and child only. Check: on
  the fixture the alternative changes the reported clashes of 320 settings and no verdict; the fixture's 1–2 and 4–5,
  4–6, 5–6 pairs are sibling walls the tests judge.
- Q: Does a gate's filter test the hue after the gate's own shift or the hue arriving from the parent? → A: After the
  shift: a chamber is dark when its own hue lies on its filter's arc (decision 3, FR-R03G1601-005). Rejected: the
  arriving hue. Check: under the alternative counterexample 2 has 0 solving settings instead of 1, and a turn of a
  gate could never light or darken its own chamber, so the dial would do nothing to the light it controls.
- Q: May the player turn a gate whose chamber is dark? → A: Yes; the turn is accepted, costs one move and recolours
  the hidden hues of the subtree, and the chamber lights when its hue leaves the arc. Rejected: refusing such turns
  (a `darkGate` rejection). Check: under the alternative counterexample 3 (start chamber dark) reaches 1 of its 12
  settings and its only solution becomes unreachable; on the fixture all 1,728 settings stay reachable either way.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned vault that loads the same everywhere (Priority: P1)

A level designer (and later the level compiler of R03-G16-03) writes a vault as small integer data. It loads into the
same state on every platform, and invalid data is refused with a reason.

**Why this priority**: every later feature (solver, compiler, scene, play) reads this data.

**Independent Test**: round-trip 10 fixed levels byte for byte and compare their fingerprints with pinned values;
feed invalid levels and read the reason codes.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded and decoded, **Then** the bytes are identical and the fingerprint
   matches its pinned value on the host and both simulator runtimes.
2. **Given** one chamber or thirteen, a parent that is not an earlier chamber, a chamber 4 levels deep or a fourth
   chamber inside one parent, a source hue 12, a shift 12, a filter width 7, every gate pinned or five turnable gates,
   a target 13, a target on the outer vault, no target at all, a budget 0 or a start that already solves, **When** it
   is loaded, **Then** it is refused with the matching reason code and nothing is half-built.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

A player turns a gate, undoes, redoes, restarts or commits. Every input becomes one normalized action; an illegal one
is refused with a reason and a cue and leaves the state exactly as it was.

**Why this priority**: the touch, keyboard and VoiceOver paths of R03-G16-06 all feed these actions.

**Independent Test**: a fixed script of at least 40 actions gives exactly the expected states and rejections.

**Acceptance Scenarios**:

1. **Given** an unpinned gate of shift 11, **When** the player turns it +1, **Then** its shift is 0, its chamber and
   every chamber nested in it move one hue step on, and one move is spent; turning it −1 brings all of them back.
2. **Given** a pinned gate, **When** the player turns it, **Then** the action is refused (`pinnedGate`) with a lock
   cue and the fingerprint is unchanged.
3. **Given** a gate id that names no gate of the level (including the outer vault, which has none), **When** the
   player turns it, **Then** the action is refused (`unknownGate`) with a shake cue; a direction other than +1 or −1
   is refused (`badDirection`).
4. **Given** a budget of 10 with 10 moves spent, **When** the player turns any gate, **Then** it is refused
   (`budgetExhausted`) and undo still works.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

A commit is solved only when every hue target shows its hue, every dark target is dark and no two lit neighbours
clash. A pool one hue step off, or a dark target with a sliver of light, is never "close enough".

**Why this priority**: the product promise is that the glowing pools mean the real state.

**Independent Test**: judge at least 8 fixed vaults and compare with an independent evaluation in the test.

**Acceptance Scenarios**:

1. **Given** the certified fixture at its solution, **When** the player commits, **Then** the outcome is solved.
2. **Given** a chamber whose target hue equals its parent's hue, **When** the player commits with that hue shown,
   **Then** the outcome is `unmatched` with that pair clashing (counterexample 1).
3. **Given** a dark target whose own filter lets its light through, **When** its parent is dark, **Then** it is dark
   too and the target holds (counterexample 2).
4. **Given** a turnable gate with chambers nested behind it, **When** it turns, **Then** every nested lit chamber's
   hue moves with it (counterexample 3).

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

A failed commit ends nothing silently: the player sees which chambers are wrong, can undo, redo or restart, and the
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

**Why this priority**: R03-G16-02 and R03-G16-03 build on it.

**Independent Test**: certify the fixture with `PuzzleValidator` and refute counterexample 1 with `ProductSearch`.

**Acceptance Scenarios**:

1. **Given** the certified fixture, **When** it is certified, **Then** the verdict is valid with shortest 5 and one
   solved setting.
2. **Given** counterexample 1, **When** the product search runs, **Then** it finishes with 0 solutions and the
   refutation checks independently.

### Certified fixture (proposal, values checked by an independent enumeration on 2026-12-23)

`r03-g16-fx-small`: a vault of 7 chambers, source hue 9, budget 10. Chamber 0 is the outer vault; chambers 1 and 2
hang inside it, chamber 3 inside 1, and chambers 4, 5 and 6 inside 3 (depth 3).

| Chamber | Parent | Shift δ | Filter (start, width) | Gate | Target |
|---|---|---|---|---|---|
| 0 | — | — | — | — | — |
| 1 | 0 | 9 | 2, 4 | pinned | — |
| 2 | 0 | 5 | 5, 0 (clear) | turnable | hue 0 |
| 3 | 1 | 11 | 5, 0 (clear) | turnable | hue 2 |
| 4 | 3 | 8 | 5, 2 | turnable | hue 10 |
| 5 | 3 | 11 | 1, 2 | pinned | dark |
| 6 | 3 | 1 | 4, 4 | pinned | hue 3 |

The walls shared are 0–1, 0–2, 1–2, 1–3, 3–4, 3–5, 3–6, 4–5, 4–6 and 5–6. At the start the hues are 9, 6, 2, 5, 1, 4
and 6, and chamber 6 is dark (6 lies on its filter's arc 4 … 7). A commit reports `unmatched(astray: [2, 3, 4, 6],
leaks: [5], clashes: [])`. Six turns are possible at the start (gates 2, 3 and 4, each ±1).

The three turnable gates give 12³ = 1,728 settings, all reachable by dial steps, and exactly one solves: gate 2 shift
3, gate 3 shift 8, gate 4 shift 8 (unchanged), with hues 9, 6, 0, 2, 10, 1 and 3, chamber 5 dark (1 lies on its arc
1 … 2) and every other chamber lit. Turning gate 3 three steps down brings chambers 4, 5 and 6 with it: chamber 4
reaches its target without its own gate turning. The fewest-move witness is 5 steps (gate 2 −1 twice, gate 3 −1 three
times), reached by 10 shortest sequences (the orders of those steps). The farthest setting is 18 steps from the start;
1,174 settings lie within the budget of 10. Over the 1,728 settings the outcomes are: solved 1; astray only 209;
astray and clashes 78; astray and leaks 850; all three 590 (every failing setting leaves a hue target astray). A
judgement that applied each gate's shift to the source hue alone (no nesting) would call no setting solved. The tests
pin the start and solution fingerprints and repeat the enumeration.

### Edge Cases

- A turn of +1 on shift 11 gives 0, and −1 on shift 0 gives 11 (`RingTurns.stepped`); no gate dial stops.
- A turn of a gate whose chamber is dark is accepted, costs a move and recolours the hidden hues of its subtree; the
  chamber may light up after the turn when its new hue leaves the filter's arc (no `darkGate` rejection exists;
  Clarifications 2026-12-23).
- A filter of width 0 is clear glass; a filter of width 6 absorbs half the ring. A width above 6 is refused, so a
  filter never absorbs more hues than it passes.
- A hue target on a dark chamber is astray, never "matched in the dark".
- Two lit siblings of equal hue clash even when neither carries a target; a lit chamber whose shift is 0 shows its
  parent's hue and clashes with it.
- Two dark chambers, or a dark and a lit chamber, never clash, whatever their hues.
- The outer vault never turns, is always lit, carries no target and takes part in the exclusion with its children.
- A level whose start already solves is refused (`startSolved`).
- A level whose every setting fails must carry `certifiedImpossible: true`; committing then reports `impossible`.
- An action with a non-increasing tick, on an ended level, with nothing to undo or nothing to redo is refused with
  cue `none`.
- With the budget spent, commit, undo, redo and restart still work; only turns are refused.
- Restart at the start with no moves spent is still accepted as one undoable step (it changes nothing but the history
  and clears redo); a commit repeated without a change returns the same judgement.
- No floating-point value exists in the kernel; every hue is reduced mod 12 at each gate, so no integer overflow is
  possible.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1601-001**: A level MUST be versioned, integer-only data holding the chambers (2 … 12) by their parents
  (chamber 0 has none; every other chamber's parent is an earlier chamber; depth at most 3; at most 3 chambers inside
  any chamber), the source hue (0 … 11), each gate's shift (0 … 11) and filter (start 0 … 11, width 0 … 6), the pinned
  gates (1 … 4 gates turnable), each chamber's target (none, a hue 0 … 11 or dark; none on the outer vault; at least
  one target), the budget (1 … 60) and the `certifiedImpossible` flag.
- **FR-R03G1601-002**: A level's canonical encoding MUST be deterministic (sorted keys, LF, integers only) through
  `CanonicalJSON`, and its fingerprint MUST be the `StableHash` SHA-256 of that encoding.
- **FR-R03G1601-003**: Loading MUST refuse invalid data with a typed error conforming to `ReasonCodedError` and a
  stable reason code `r3-g16.<code>` per case: `version`, `id`, `chambers`, `nesting`, `source`, `shift`, `filter`,
  `pinned`, `targets`, `budget` and `startSolved` (11 codes; the plan's data model gives the rule of each). The id
  check MUST use `CurriculumText.isSlug`.
- **FR-R03G1601-004**: Every hue MUST be a shared `HueStep` and every transfer its `adding(_:)`; every gate turn MUST
  use the shared `RingTurns`, and the nested recolouring MUST follow the shared `DriveTree` turning; no second hue
  ring, ring arithmetic or tree walk is written.
- **FR-R03G1601-005**: The vault MUST follow decisions 1 … 4 exactly: a chamber's hue is (h_parent + δ) mod 12; a
  chamber is lit when its parent is lit and its hue lies off its filter's arc ((h − a) mod 12 ≥ w); the outer vault is
  lit with the source hue.
- **FR-R03G1601-006**: The readout MUST give every chamber's parent, depth, hue, glyph, whether it is lit, its target
  and whether that target holds; each gate's shift, filter and pin; and the clashing pairs. It MUST equal an
  independent evaluation written in the tests.
- **FR-R03G1601-007**: The win predicate MUST hold exactly when every hue target is lit with its hue, every dark
  target is dark and no two lit neighbours share a hue; it depends only on the setting. A constraint form MUST judge a
  setting given as the shifts of the turnable gates decided so far (in chamber order): a chamber is decided when every
  turnable gate on its path is decided, and only decided chambers are judged; constraint 0 refutes an astray hue
  target, constraint 1 a leaking dark target and constraint 2 a clash between two decided lit neighbours. A setting
  that solves is never refuted, and a full setting is refuted exactly when it fails.
- **FR-R03G1601-008**: Actions MUST be normalized into `ColorVaultsAction` (turn, undo, redo, restart, commit) with
  stable gate ids (`g<chamber>` for chamber 1 … n − 1, canonical: no sign, no leading zero), a direction (+1 or −1)
  for a turn and a tick; rejections MUST carry a reason and a cue and leave the state unchanged. A turn is never
  refused for what the vault then shows; it is judged at commit only.
- **FR-R03G1601-009**: Play MUST provide undo and redo by snapshot (every gate's shift and the moves spent), an
  undoable restart to the level's start that resets the moves to 0, and a budget check before any turn only; every
  accepted turn and every restart clears the redo stack; a failed commit MUST leave play open, and a solved commit MUST
  end it.
- **FR-R03G1601-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g16-color-vaults`, moves (the
  shared `DialTurn`, control = the chamber index of the gate) as the turns the level allows (each turnable gate in
  chamber order, +1 before −1), and the outcome of decision 5.
- **FR-R03G1601-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform; a
  readout hash and a judgement digest (the bounded reachable settings of `ReachableDigest`) MUST be pinned on the host
  and both simulator runtimes.
- **FR-R03G1601-012**: The kernel MUST have no random source, wall clock, floating-point truth, UIKit, GL or shader
  dependency, and MUST import no type of another game.

### Input schema (the stored level, proposal)

| Field | Type | Rule |
|---|---|---|
| `version` | integer | 1 |
| `id` | string | slug, at most 32 characters |
| `parents` | array | one entry per chamber (2 … 12): −1 for chamber 0, an earlier chamber for every other |
| `source` | integer | 0 … 11 |
| `shifts` | array | one shift 0 … 11 per chamber, the start values; 0 for chamber 0 |
| `filterStarts` | array | one arc start 0 … 11 per chamber; 0 for chamber 0 |
| `filterWidths` | array | one arc width 0 … 6 per chamber; 0 for chamber 0 |
| `pinned` | array | sorted, distinct chambers 1 … n − 1 whose gates never turn; 1 … 4 gates not pinned |
| `targets` | array | one per chamber: −1 none, 0 … 11 a hue, 12 dark; −1 for chamber 0; at least one not −1 |
| `budget` | integer | 1 … 60 |
| `certifiedImpossible` | boolean | true only for a level every setting of which fails (see below) |

The chambers form one tree with chamber 0 at the root; its depth is at most 3 and no chamber holds more than 3. The
settings of the turnable gates number 12^m for m turnable gates, at most 20,736 (`pinned` refuses m = 0 or m > 4). A
level whose start setting already solves is refused (`startSolved`). The refutation behind `certifiedImpossible` is
proven by the solver and compiler (R03-G16-02, 03).

### Key Entities

- **Level**: the stored vault above.
- **Setting**: the shift of every gate.
- **Readout**: each chamber's hue, glyph, light and target state; each gate's shift, filter and pin; the clashes.
- **Judgement**: solved, or `unmatched` (the astray, leaking and clashing chambers), or impossible.
- **Play**: the setting, moves spent, tick, undo and redo stacks and the outcome.
- **Action and rejection**: the normalized input and its refusal with reason and cue.

## Success Criteria *(mandatory)*

- **SC-R03G1601-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2 and 26.5 simulators).
- **SC-R03G1601-002**: At least 12 invalid-level cases are each refused with their reason code, one or more per code.
- **SC-R03G1601-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections, with
  every rejection leaving the fingerprint unchanged.
- **SC-R03G1601-004**: The readouts and judgements of at least 8 fixed vaults equal an independent evaluation in the
  test, including an astray target, a leak, a clash, a subtree darkened by an outer filter and a full solution.
- **SC-R03G1601-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases.
- **SC-R03G1601-006**: `PuzzleValidator.certify` reports `valid` with shortest 5 and one solved setting on the
  certified fixture.
- **SC-R03G1601-007**: On counterexample 1, an exhaustive `ProductSearch` over its turnable gate finishes with
  0 solutions and `RefutationChecker` accepts the refutation.
- **SC-R03G1601-008**: The readout hash and the judgement digest are pinned and equal on 3 of 3 platforms, and the
  three counterexamples are reported exactly as written.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; no random source, no wall
  clock, no shader. The tick on each action is only checked for monotonicity. Replays are compared by the fingerprint
  after each action. A shuffled action list either reproduces the same setting with the same fingerprint or is
  rejected at its first stale tick or first refused turn. The fingerprint of play covers the setting, the moves spent
  and the outcome but not the last tick, so the same accepted actions on different ticks give the same fingerprints.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue. Checks run in this order:
  level ended, stale tick (at or below the last accepted tick; the first action may carry any tick ≥ 0), unknown gate,
  bad direction, pinned gate, budget exhausted; undo and redo with an empty list are refused as nothing to undo or
  redo.
  - `shakeGate`: an unknown gate (`unknownGate`: an id that is not a canonical `g<k>` of a chamber 1 … n − 1 of the
    level) or a direction other than +1 or −1 (`badDirection`);
  - `lockGate`: a pinned gate (`pinnedGate`);
  - `flashBudget`: a turn over budget (`budgetExhausted`);
  - `none`: a stale tick, an ended level (`levelEnded`), nothing to undo, nothing to redo.
- **UI behaviour:** none in this feature. The vault, its glass rooms, the gates' dials, the pools and the light tubes
  are presented from R03-G16-04 on; the renderer's acceptance uses actual screenshots captured from the GL renderer
  there, never mockups, and its procedural glass polygons, spline light tubes and hue transforms are code-only
  procedural art (no image, model or generated asset). Every chamber also shows its hue by its glyph and number and
  its target and light by symbols, so colour is never required (the source's "near-similar hues" risk).
- **Limits:** at most 12 chambers, depth 3, 3 chambers inside any chamber, 4 turnable gates (20,736 settings), budget
  60. One judgement walks at most 12 chambers and 21 wall pairs (11 parent–child, at most 10 sibling). The judgement
  digest is defined only for levels of at most 4,096 reachable settings (at most 3 turnable gates).

## Counterexamples (real cases the rules must catch)

All three were checked by an independent enumeration of every setting on 2026-12-23; the tests repeat that check.
Each is a vault of 5 chambers with one turnable gate (12 settings) and three pinned gates, budget 6.

1. **A pool may not echo its parent (impossibility certificate).** `r03-g16-cx-clash`: parents −1, 0, 0, 0, 3;
   source hue 4; shifts 0, 11, 6, 1, 7; filters (start, width) (0, 0), (4, 3), (7, 0), (8, 2), (3, 0); gate 3
   turnable; targets: chamber 2 hue 10, chamber 3 hue 4. Chamber 3 can show hue 4 only at shift 0, where it clashes
   with the outer vault (hue 4); all 12 settings fail (9 leave chamber 3 astray alone, 1 clashes 0–3, 2 are astray
   and clash with chamber 1 or 2). The start reports `unmatched(astray: [3], leaks: [], clashes: [])`; the level must
   carry `certifiedImpossible: true`, and an exhaustive search finds 0 solutions. A judgement without the exclusion
   would call shift 0 solved, 1 step from the start.
2. **An outer filter darkens the whole subtree (unique puzzle).** `r03-g16-cx-shade`: parents −1, 0, 0, 1, 2; source
   hue 0; shifts 0, 7, 4, 9, 10; filters (0, 0), (8, 0), (2, 4), (2, 4), (3, 2); gate 1 turnable; targets: chamber 3
   hue 11, chamber 4 dark. Chamber 2 (hue 4) lies on its filter's arc 2 … 5 and is dark, so chamber 4 inside it is
   dark although its own filter (arc 3 … 4) lets its hue 2 through. Exactly one setting solves: gate 1 shift 2 (5
   steps down from 7), with hues 0, 2, 4, 11, 2 and chambers 2 and 4 dark. A judgement that darkened only the chamber
   behind a filter, not the chambers nested in it, would see chamber 4 lit and find no solving setting at all.
3. **One turn moves the nest (unique puzzle).** `r03-g16-cx-nest`: parents −1, 0, 1, 2, 1; source hue 2; shifts 0,
   7, 6, 1, 4; filters (0, 0), (4, 2), (3, 4), (2, 2), (0, 3); gate 2 turnable; targets: chamber 2 hue 10, chamber 3
   hue 11. At the start chamber 2 (hue 3) lies on its arc 3 … 6 and it and chamber 3 are dark (`unmatched(astray:
   [2, 3], leaks: [], clashes: [])`). Exactly one setting solves: gate 2 shift 1 (5 steps down from 6), which moves
   chamber 2 to hue 10 and chamber 3, nested inside it, to hue 11 in the same turns. A judgement that applied each
   gate's shift to the source hue alone would find no solving setting.

## Rejection as a duplicate

This feature is rejected if an existing experience module already provides Color Vaults rules. None exists. It never
adds a second hue ring, tree, puzzle contract, product search, canonical encoding or fingerprint. It is also rejected
if the plan finds that its levels can be expressed unchanged as levels of an existing game; the differences that make
that impossible are (only here does one turn shift the hue of every chamber reached through a gate, and a
subtractive filter darken every chamber behind it):

- **Gradient Locksmith (R03-G06):** concentric wheels of painted sectors; a turn rotates a wheel's painting by one
  spoke (geared wheels follow it through the shared `DriveTree`), and pins (outer = inner + δ) and the exclusion
  compare the fixed hues of two wheels at each spoke. No hue is ever shifted by a turn, no light passes a gate, nothing
  is absorbed and no chamber goes dark. Here the same tree walk carries a hue shift down a nest of chambers.
- **Color Alchemy Spires (R03-G05):** stacked towers transform one incoming beam's hue along one fixed path to a
  target spectrum; one beam, no branching, no nested subtree and no exclusion between neighbours.
- **Spectrum Garden (R03-G13):** lamps shine hues through panes to adjacent flowers, summed mod 12; here nothing is
  summed and each chamber is reached by one path.
- **Prism Symphony (R03-G03):** three hue waveforms combined into a target chord; no chambers or gates.
- **Neon Mosaic Route (R03-G12):** one colour wave through every square, built by swapping tiles; nothing nests.
- **Interference Orchard (R03-G15):** amplitudes summed at spots with travel delay; no hue ring.
- **Round two (Hue Compass R02-G04, Colorfall Canyons R02-G05):** a hidden hue target found by compass probes, and
  dye fractions routed by carved sluices; neither nests chambers or absorbs hues.

`ColorVaultsCore` imports no type of another game.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core (fingerprints, readout hash and judgement
  digest on both runtimes), each with run-check evidence.
- CI runs the new target (round-three host group c gains `ColorVaults`).
- The VisualCore API baseline (only the `isOnArc` and `adjacentPairs` lines added) and the documented-API checks pass.
- The reference regression in two chunks passes when VisualCore changes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/Package.swift`: targets `ColorVaultsCore` and `ColorVaultsCoreTests` added.
- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsField.swift`: settings, hues, light, the readout, the
  judgement and its constraint form.
- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/ColorVaults/CoreTests/` (level, field, play, puzzle, the three
  counterexamples, the certified fixture, replay and digests).
- `Packages/VisualCore/Sources/VisualCoreMath/HueStep+Arc.swift` and `DriveTree+Adjacency.swift`, with their tests
  `HueStepArcTests.swift` and `DriveTreeAdjacencyTests.swift` in `Packages/VisualCore/Tests/VisualCoreMathTests/` and
  their lines in `docs/api/visualcore-public-api.txt`.
- `.github/workflows/ci.yml`: round-three host group c gains `ColorVaults`.
- `README.md` and `docs/automatedtesting.md`: the new target and its tests, updated with the gate record.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G16 joins the fifteen
  round-three games there. It is linked into the app only from R03-G16-10 as a candidate and integrated at X-R03-G16.
- Every decision of "Decisions recorded at specify" is an autonomous assumption under the owner's standing delegation;
  the clarify step may revisit any of them with the same rule (the safest well-supported option, recorded).
- Chambers, gates and their states are readable as numbers, glyphs and symbols; colour alone is never required.
- The fixture and counterexample values are proposals checked by an enumeration outside the repository; the tests
  that pin them are written in this feature and are the only evidence.
- The traceability to the two prior completions is the reuse of pieces they used or lifted, all committed and tested:
  Surface Sonata (R03-G14-01, its core and the lifted `CyclicProfile.harmonicSum` and `CyclicProfile.descent` committed
  with 64 + 14 host tests passing) and Interference Orchard (R03-G15-01, its core and the lifted
  `CyclicProfile.weightedSum` and `GridPoint.manhattanDistance` committed with 70 + 9 host tests passing); both records
  wait on the simulator checks. Their play, rejection, constraint and pinning shapes this kernel follows, and it uses
  their `DialTurn` move; the hue ring is Prism Symphony's lifted `HueStep` (R03-G03-01) and the nested turning Gradient
  Locksmith's lifted `DriveTree` (R03-G06-01).
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 17078–18142: the design (sections 5.16.1–5.16.6, from line
    17078), the prompts (from line 17157) and the level manifest, acceptance scenarios and fault matrix that follow;
    the cross-round notes at line 1083.
  - `docs/catalog/experience-catalog.json`: R03-G16 (golden seed `860f8fc32474`).
  - Auto-Creator.md section 9.1, the R03-G16 card.
