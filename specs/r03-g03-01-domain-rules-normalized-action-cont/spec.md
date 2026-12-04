# Feature Specification: R03-G03-01 — Prism Symphony: domain rules and normalized action contract

**Feature Branch**: `r03-g03-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G03-01 (migration ledger, game feature of experience R03-G03) · FR-R03G0301-###,
SC-R03G0301-###, T-R03G0301-###

**Input**: the archived R03-G03-01 `/speckit-specify` prompt (round3.md 5.3.7, line 3314), with the canonical overrides
of the invocation. The feature contract reads: "Implement exact game state, action sanitization, illegal move failures
and win predicates; no renderer-owned truth" for Prism Symphony ("Combine three color waveforms into a target spatial
chord").

Canonical overrides:

- **Packaging (ADR-0009).** Prism Symphony is experience R03-G03 (`r03-g03.prism-symphony`, premium) inside the one
  VisualCore app.
  - The source's `Apps/PrismSymphony` and `Packages/GameModules/PrismSymphonyCore` become the experience module
    `Packages/ExperiencesRound03/PrismSymphony` in the existing package `Packages/ExperiencesRound03`.
  - This feature adds the game's pure Core target `PrismSymphonyCore` with its tests.
  - Catalog registration, the adapter and the renderer come in later features of R03-G03 and its gate X-R03-G03.
  - No app target, bundle identifier, XcodeGen scheme or per-game store listing is created.
  - The source's candidate bundle identifier and price are superseded. Entitlement comes from the shared purchase
    controller (premium, UA-F08).
- **Superseded parts of the source prompt.** The price and "no IAP" are superseded, and so are the Round 3 lock and the
  per-round device campaign (ImplementationLock-100 replaces them). **Device-only items:** none (pure logic).
  **Owner-only items:** none.
- **Canonical content.** The archived 100-level manifest is the canonical content
  (`python3 scripts/planning_index.py levels --experience R03-G03`): 10 worlds of 10 levels, tiers 1 … 10, each with a
  seed and a "spectral constraint grid config" index. The source caps solver depth per world (14, 18, … 50 moves) and
  the number of distinct controls per world (1, 1, 1, 2, 2, 2, 3, 3, 3, 4). The levels, their compiler and their
  solver are R03-G03-02 and R03-G03-03. This feature defines the state, actions and predicates those levels use.
- **Shared code first (owner ruling 2026-12-03: as much logic as possible in VisualCore).** The source's state model
  ("discrete hue index h in Z_12; edge transfer h_next = (h + δ) mod 12; secondary glyph code") is shared word for word
  by at least ten later chromatic-logic games (R03-G05, G06, G12, G13, G16, G17, R04-G09, G13, G18 and more). The hue
  ring, the glyph code and the three-note chord sets are therefore proposed as a shared, game-free VisualCore kernel
  (working name `HueRing` and `HueChord`); only the voices, prisms, junctions and play of Prism Symphony live in the
  game's Core.
- **Shared features used.** R03-F07 (`LevelPipeline` and the R02-F23 puzzle contract `PuzzleRules`: the kernel is a
  puzzle contract, so R03-G03-02 can certify levels) and `StableHash` (fingerprints). R03-F03, F04, F05, F06 and F08
  serve the renderer and controls of later features, not this kernel.
- **Model.** R03-G01-01 (Harmonic Helix) and R03-G02-01 (Ripple Clockwork) set the pattern followed here: stored form,
  records, refusals, undo by snapshot and the plan-then-commit shape. Prism Symphony shares no game type with them (see
  "Rejection as a duplicate").

## Product meaning

Three waveforms of coloured light, the voices A, B and C, each start from a source with a fixed hue on a twelve-step
colour wheel. Each voice travels along its own spline tube through a sequence of glass prisms. Every prism shifts the
hue of the light that passes through it by its transfer δ (one to eleven steps round the wheel), so a voice's hue after
a prism is its hue before plus δ, modulo 12.

Some prisms lie on two or three voices at once, so turning one prism retunes several voices together. The player turns
the adjustable prisms. Where the three tubes meet at a junction, the three hues sound a chord: a set of three hue
steps such as a "major" shape {r, r + 4, r + 7}. The level is solved when every junction sounds its target chord and no
two neighbouring tubes carry the same hue (the unique-neighbour exclusion). The last junction, where the tubes end, is
the target spatial chord.

The truth is CPU integer arithmetic in Z_12. The renderer only portrays snapshots.

## Clarifications

### Session 2026-12-03

Answered autonomously under the owner's standing delegation, taking the safest well-supported option each time, as in
R03-G01-01 and R03-G02-01. Facts checked read-only in committed code: VisualCore has no hue-ring or chord kernel yet
(no `Z_12` arithmetic outside the shell's colour choices); `PuzzleRules` has `rulesID`, `moves(in:)`,
`apply(_:to:) -> State?` and `isSolved(_:)`; `StableHash.sha256Hex` fingerprints bytes.

- Q: What exactly is "combine three color waveforms"? → A: Three voices, each a source hue and an ordered path of
  prisms. The hue of voice *v* after the *k*-th prism of its path is h(v, k) = (s_v + δ_1 + … + δ_k) mod 12, with
  h(v, 0) = s_v. A prism on several paths applies its one δ to each of them.
  - Rejected: additive RGB mixing (the source names "fake additive mixing rules" as a numeric risk; hue steps are
    exact and colour-blind-safe with the glyph code); free real hue angles (no exact equality).
- Q: What is a chord, and when is it "sounded"? → A: A chord kind is one of six fixed three-step shapes in Z_12:
  major {0, 4, 7}, minor {0, 3, 7}, diminished {0, 3, 6}, augmented {0, 4, 8}, suspended {0, 5, 7} and quartal
  {0, 5, 10}. A junction names, for each of the three voices, a position k_v on its path and a target: a kind and
  either a root r (the set {r + i}) or "any root" (some r). It is sounded when the set {h(A, k_A), h(B, k_B),
  h(C, k_C)} equals the target set; voice order does not matter (a spatial chord is a set).
  - Rejected: a two-voice interval target (too close to Gradient Locksmith's matching hues); weighted sums (not a
    chord).
- Q: What is the unique-neighbour exclusion? → A: Two voice positions that the level lists as neighbours (tubes that
  run side by side in space) must carry different hues. Every prism shared by two or three voices adds its outgoing
  positions as neighbours automatically, so a shared prism never emits two voices of one hue.
  - Rejected: requiring every pair of voices to differ everywhere (most chords would be unreachable).
- Q: What can the player change, and what does a move cost? → A: An adjustable prism has a sorted list of allowed
  transfers (2 … 11 distinct values in 1 … 11) and a current index. Turning it ±1 moves the index round the list (it
  wraps: a prism rotates), and setting it to an index is direct. Each costs 1 move. Undo, redo, restart and commit are
  free. A fixed prism has one transfer and no control.
  - A commit that solves sets `solved`; one that does not sets `blocked(reason)` while moves remain and
    `failed(.noMovesLeft)` when none remain.
  - A level may carry `certifiedImpossible: true` only in negative fixtures; committing on it fails with `.impossible`.
  - Rejected: charging moves for undo (against the storyboard's "a wrong action gets a preview and undo").
- Q: The source asks for the win "held for 5 fixed ticks". What does that mean here? → A: The judgement depends only on
  the prism settings, so a solved setting stays solved on every tick until the next action; the level stores
  `hold: 5`, the resonance length that the renderer of later features shows as the chime, and the kernel reports it.
  - Rejected: making the player wait 5 ticks before a commit counts (an artificial wait timer, which the source
    forbids).
- Q: What is the secondary glyph code? → A: A colour-independent symbol for each hue: shape = h div 3 (one of four
  shapes) and marks = (h mod 3) + 1 (one to three marks). It is injective, so every hue has its own glyph, and it is
  part of the shared kernel with a short text name per hue for VoiceOver.
- Q: When a commit does not solve, which reason is reported? → A: The first unsounded junction in junction order
  (`unsoundedChord(junction)`), otherwise the first equal-hue neighbour pair in a stated order
  (`conflict(first, second)`). One reason only, chosen deterministically; the judgement still carries every fact.
- Q: What are the puzzle contract's state and moves? → A: The `PuzzleRules` state is the prism indices only; moves are
  every adjustable prism's −1 and +1 in prism order, always listed; `apply` never refuses (prisms wrap). The move
  budget is not part of the puzzle state; the validator's fairness budget bounds the search length instead.
- Q: Which parts of the archived clarify list (camera, gesture timing, geometry, shading, persistence, catalog,
  fallback paths, resource caps) does this feature decide? → A: Only the stored level schema (schema 1, canonical
  JSON). The rest belongs to later R03-G03 features (levels 02–03, renderer 04–05, controls 06, persistence 08,
  packaging 10).

Second pass (`/speckit-clarify`, 2026-12-03), after reading the public signatures: `PuzzleRules` (associated `State`
and `Move`, both `Hashable & Codable & Sendable`; `rulesID`, `moves(in:)`, `apply(_:to:) -> State?`,
`isSolved(_:)`), `PuzzleValidator.certify(_:rules:) -> PuzzleCertificate`, and `StableHash.sha256Hex(_: [UInt8])` in
`VisualCoreMath`.

- Q: What shape does the shared hue and chord kernel take, and where does it live? → A: Two pure value types in
  `VisualCoreMath` (beside `StableHash`, no dependencies): a hue step of the fixed ring of 12 (stored 0 … 11; adding a
  transfer, the signed circular difference in −5 … 6, the circular distance 0 … 6, the glyph code and a short name) and
  a chord kind (the six shapes, its pitch set at a root, and "the roots at which a set of three steps sounds this
  kind", empty when none). The ring size is fixed at 12: every chromatic game of the catalogue states Z_12.
  - Rejected: a generic ring size (test burden for no catalogue game); placing it in the game's Core (ten later games
    would copy it, against the owner's reuse ruling).
- Q: When is a junction list or a neighbour list valid? → A: Junctions are listed in play order; each voice's
  positions never decrease from one junction to the next, no two junctions name the same three positions, and the last
  names the three path ends. A neighbour pair joins two positions of different voices; a pair that a shared prism
  already implies, or a pair listed twice in either order, is refused (`r3-g03.neighbour`), so each pair is judged
  once.
  - Rejected: allowing pairs within one voice (consecutive hues already differ, because transfers are 1 … 11).
- Q: In which order are conflicts found, so the reported reason is stable? → A: Listed neighbour pairs in stored order,
  then implied pairs in prism order, each with the voice pairs (A, B), (A, C), (B, C). The first equal-hue pair is the
  reason; the judgement lists all of them in that order.
- Q: Does setting a prism to its current index cost a move, and how do undo and redo fail? → A: A set to the current
  index is accepted and costs 1 move, like Ripple Clockwork's set (the player chose it; no hidden free move). Undo with
  nothing to undo and redo with nothing to redo are rejected (`nothingToUndo`, `nothingToRedo`, cue `none`) and change
  nothing; any accepted turn or set clears the redo stack.
- Q: Are a stale or ended-level action and its rejection part of the replay? → A: Yes. A replay re-applies the whole
  action list, rejections included; a rejection changes no state, so replaying it reproduces the same fingerprint and
  the same reason. After `solved` or `failed`, a turn, set or commit is rejected with `levelEnded`; undo, redo and
  restart still work, as in Ripple Clockwork (undo from `solved` returns to the setting before the solving commit).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A level is an exact, versioned state that loads the same everywhere (Priority: P1)

A level is stored as versioned data. It holds:

- the three voices, each with a source hue and a path of prisms;
- the prisms, each fixed (one transfer) or adjustable (an allowed list and a start index);
- the junctions (a position on each voice's path and a target chord);
- the neighbour pairs;
- the move budget and the hold length (5).

Loading a level and reading back its canonical form gives the same bytes and the same fingerprint on every platform.

**Independent Test**: a fixed level round-trips through encode and decode byte for byte, and its fingerprint equals a
pinned value on the host and both simulators. A level with any field out of range is refused, and the refusal names
that field.

**Acceptance Scenarios**:

1. **Given** a valid level, **When** it is encoded, decoded and encoded again, **Then** the bytes are equal and the
   fingerprints match.
2. **Given** a level with a transfer of 0 or 12, a path naming a missing prism, a junction position past its path's
   end, or a last junction that is not at the three path ends, **Then** loading is refused with a typed error and a
   reason code.

### User Story 2 - Player input becomes a normalized action, and illegal actions change nothing (Priority: P1)

Every input becomes a `PrismSymphonyAction`: turn prism *p* by ±1, set prism *p* to index *i*, undo, redo, restart or
commit. Each action carries a stable control id and the tick it was made on. An illegal action is rejected with a typed
reason and a visual cue, and the state is unchanged. The illegal cases are:

- an unknown control, or a fixed prism;
- an index outside the prism's allowed list, or a turn amount other than ±1;
- an action after the level has ended;
- an action over budget;
- a stale tick.

**Independent Test**: a fixed script of actions produces a fixed sequence of states and rejections. Every rejected
action leaves the state fingerprint unchanged and gives the expected reason.

**Acceptance Scenarios**:

1. **Given** a prism with allowed transfers [2, 5, 9] at index 2, **When** the player turns it +1, **Then** it wraps to
   index 0 (transfer 2). A "set" to index 3 is rejected with `indexOutOfRange`.
2. **Given** a fixed prism, **When** the player turns it, **Then** the turn is rejected with `fixedPrism`.
3. **Given** a budget of 14 moves with 14 spent, **When** the player turns a prism, **Then** the turn is rejected with
   `budgetExhausted`. Undo and restart still work.

### User Story 3 - The win predicate is exact and decided by the CPU only (Priority: P1)

The level is won when every junction sounds its target chord and every neighbour pair carries two different hues.
Every hue is an exact element of Z_12, so no tolerance or rounding exists.

**Independent Test**: fixed settings are each judged against an independent brute-force evaluation in the test (every
hue recomputed from the sources by explicit sums, and every chord matched against all twelve roots):

- one that wins;
- one that misses a chord by one prism step;
- one that sounds every chord but puts one hue on two neighbouring tubes;
- one that sounds the right chord kind at the wrong fixed root;
- one that wins at an "any root" junction with a transposed chord.

**Acceptance Scenarios**:

1. **Given** the prisms at the level's witness setting, **When** the player commits, **Then** the result is `solved`
   with every junction's hues reported.
2. **Given** a setting that sounds every chord but leaves two neighbouring tubes with the same hue, **Then** the
   result is `blocked(.conflict)`, never `solved`.

### User Story 4 - Failure, undo and restart are explicit and never corrupt state (Priority: P2)

The level reports `failed` with a reason in two cases:

- a commit that does not win when no moves remain;
- an impossible state certificate (no prism setting can satisfy the junctions), when the level carries one.

An action over budget is rejected, not failed. Undo restores the exact previous state, including the moves spent. Undo
also works from `failed`. Restart returns to the level's start.

**Independent Test**: a scripted sequence reaches `failed`, then undo returns the exact earlier fingerprint, and
restart returns the start fingerprint. A failure never changes the stored level.

### User Story 5 - The rules are a puzzle contract that the shared pipeline can certify (Priority: P2)

The kernel conforms to the shared puzzle contract, so the R03-F07 pipeline and its validator can generate and certify
Prism Symphony levels in R03-G03-02.

- The moves are the prism turns of ±1, always listed in the same order (adjustable prisms in level order; for each,
  −1 before +1).
- The solved state is the win predicate.
- `rulesID` is `r03-g03-prism-symphony`.

**Independent Test**: on a small fixed level, `PuzzleValidator.certify` with a known 3-move solution reports `valid`,
with shortest length 3.

### Edge Cases

- **Hue wrap:** 11 + 3 is 2 (mod 12); sums are taken in integers and reduced once per step, so no negative hue exists.
- **Prism wrap:** turning +1 from the last allowed transfer returns to the first; −1 from the first goes to the last.
- **Symmetric chords:** an augmented chord {0, 4, 8} equals its own transpositions by 4 and 8, so "any root" finds it
  for three roots; the predicate asks only whether some root matches, so the count does not matter.
- **Repeated hue at a junction:** a set of three positions with two equal hues has two elements and can never equal a
  three-step chord; it is unsounded.
- **One voice passing a prism twice:** refused on load (a path lists each prism at most once), so a voice never
  doubles a transfer by looping.
- **Near-similar hues (source numeric risk):** neighbouring hues one step apart are legal but always carry different
  glyphs (shape or marks differ), so no colour judgement is needed.
- **Too many elements:** more than 24 prisms, 12 prisms on one path, 6 junctions or 32 neighbour pairs is refused on
  load.
- **Stale actions:** an action whose tick is older than the last applied action is rejected (`staleTick`). Equal ticks
  are allowed. Rejections are part of a replay and reproduce the same fingerprint and reason.
- **Ended level:** after `solved` or `failed` a turn, set or commit is rejected with `levelEnded`; undo, redo and
  restart still work.
- **Accessibility:** this kernel has no UI. Its status values (solved, blocked and failed, each with a reason), the hue
  names and the glyph codes are text-describable for later features.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0301-001**: A level MUST be versioned, integer-only data holding the three voices (source hue and prism
  path), the prisms (fixed transfer, or allowed list and start index), the junctions, the neighbour pairs, the move
  budget and the hold length (5), within the limits of the input schema.
- **FR-R03G0301-002**: A level's canonical encoding MUST be deterministic: sorted keys, LF line endings, integers only.
  Its fingerprint is the SHA-256 of that encoding (`StableHash`).
- **FR-R03G0301-003**: Loading MUST refuse invalid data with a typed error and a reason code (`r3-g03.*`), naming the
  first bad field in a stated order.
- **FR-R03G0301-004**: A shared, game-free kernel in `VisualCoreMath` MUST provide the hue ring of Z_12 (a hue step
  0 … 11, adding a transfer, the signed circular difference −5 … 6, the circular distance 0 … 6, the glyph code and a
  hue name) and the six chord kinds (pitch set at a root, and the roots at which three steps sound the kind), with
  `///` docs, an API baseline update and its own tests (second pass, clarification 1).
- **FR-R03G0301-005**: The hue of each voice at each position of its path MUST be computed with that kernel as the
  running sum of clarification 1, exact in Z_12.
- **FR-R03G0301-006**: A junction test MUST decide, by exact set equality, whether the three hues sound the target
  chord (fixed root or any root).
- **FR-R03G0301-007**: The win predicate MUST hold when every junction is sounded and every neighbour pair (listed or
  implied by a shared prism) carries two different hues; it depends only on the prism settings, never on the commit
  tick. A non-solving judgement names one reason: the first unsounded junction, otherwise the first conflicting pair.
- **FR-R03G0301-008**: Actions MUST be normalized into `PrismSymphonyAction` (turn, set, undo, redo, restart, commit,
  with a control id and a tick) and validated in the order: level ended, stale tick, control id, fixed prism, amount,
  range, budget. Rejection returns `ActionRejected(reason, cue)` and leaves the state unchanged. Undo and redo with
  nothing to undo or redo are rejected (`nothingToUndo`, `nothingToRedo`); a set to the current index costs 1 move.
- **FR-R03G0301-009**: Play MUST provide undo and redo by snapshot (moves spent included), restart, and the result
  states `playing`, `solved`, `blocked(reason)` and `failed(reason)`.
- **FR-R03G0301-010**: The kernel MUST conform to `PuzzleRules`, with rulesID `r03-g03-prism-symphony`, moves of ±1
  per adjustable prism in a fixed order, and solved equal to the win predicate. `PuzzleValidator.certify` MUST certify
  a small fixed level.
- **FR-R03G0301-011**: A replay of an action list MUST reproduce the same state fingerprints on every platform, and a
  digest of the judgements of every setting of a small fixed level MUST hash equal on the host and both simulators.
- **FR-R03G0301-012**:
  - The target `PrismSymphonyCore` and its tests MUST be added to `Packages/ExperiencesRound03`.
  - Its host tests MUST run in CI with the package's existing job.
  - No app target or scheme is added, and no existing target changes behaviour.

### Input schema (the stored level, proposal)

```text
schema: 1
id: "r03-g03-L001" (lowercase slug)
prisms: [ { allowed: sorted distinct transfers 1…11 (1 entry = fixed, 2…11 = adjustable), start: index into allowed } ]
        (1…24; at least one adjustable)
voices: [ { source: hue 0…11, path: [prism index] (1…12, each prism at most once per path) } ] (exactly 3: A, B, C)
junctions: [ { at: [k_A, k_B, k_C] (0…path length), kind: major|minor|diminished|augmented|suspended|quartal,
               root: 0…11 or null (any root) } ]
           (1…6; positions not decreasing along each voice; no two junctions alike; the last at the three path ends)
neighbours: [ { a: [voice, k], b: [voice, k] } ] (0…32; two different voices; no pair twice in either order; no pair
            that a shared prism already implies)
budget: 1…50 moves; hold: 5; certifiedImpossible: false (true only in negative fixtures)
```

Impossible states, each refused:

- a path naming a missing prism, or naming one prism twice;
- a transfer of 0 or ≥ 12, an unsorted or repeated allowed list, or a start outside it;
- a level with no adjustable prism;
- a junction position past its path's end, positions that decrease along a voice, or a last junction that is not at
  the path ends;
- a neighbour pair within one voice, repeating another pair (in either order) or repeating a pair implied by a shared
  prism;
- an encoding whose fingerprint differs from its content.

### Key Entities

- **Level**: id, prisms, voices, junctions, neighbours, budget, hold.
- **State**: the level fingerprint, the prism indices, the moves spent, the last tick and the status.
- **Action**: the kind (turn, set, undo, redo, restart or commit), the control, the amount, and the tick.
- **Rejection**: the reason and the cue.
- **Judgement**: for each junction, the three hues and whether it is sounded (and at which root); the conflicting
  neighbour pairs, if any.

## Success Criteria *(mandatory)*

- **SC-R03G0301-001**: 10 fixed levels round-trip byte for byte. Their fingerprints match pinned values on 3 of 3
  platforms (host, iOS 27.2, iOS 26.5).
- **SC-R03G0301-002**: At least 12 invalid-level cases are each refused with their reason code.
- **SC-R03G0301-003**: A fixed script of at least 40 actions gives exactly the expected states and rejections. 100% of
  rejected actions leave the fingerprint unchanged.
- **SC-R03G0301-004**: The judgements of at least 8 fixed settings equal an independent brute-force evaluation in the
  test. They cover: win, chord miss by one step, neighbour conflict, wrong fixed root, any-root transposed win,
  augmented symmetry, repeated hue at a junction, and a conflict implied by a shared prism.
- **SC-R03G0301-005**: Undo and restart restore the exact earlier fingerprints in 100% of a fixed set of at least 10
  cases, including undo from `failed`.
- **SC-R03G0301-006**: `PuzzleValidator.certify` reports `valid` with shortest 3 on the fixed small level, and rejects
  1 level whose witness does not solve.
- **SC-R03G0301-007**: The shared hue and chord kernel passes its own tests (all 144 sums and differences, all 12
  glyphs distinct, all 6 kinds at all 12 roots), and the judgement digest of the small level is equal on 3 of 3
  platforms.
- **SC-R03G0301-008**:
  - The new target's host tests run in CI.
  - The VisualCore API baseline changes only by the new hue and chord declarations.
  - The reference regression passes 7 of 7.

## Replay, invalid actions, UI and limits

- **Replay strategy:** state is a pure function of the level and the accepted action list; the kernel has no random
  source, no clock and no shader (GLSL portability is first tested in R03-G03-04). The tick on each action is only
  checked for monotonicity and never read as a clock. Replays are compared by the fingerprint after each action, and
  the judgement digest proves that the platforms agree.
- **Invalid action:** the state is unchanged and the rejection carries its reason and a cue (`shakePrism`,
  `lockPrism`, `flashBudget` or `none`) for later presentation.
- **UI behaviour:** none in this feature. Voices, prisms, junctions and status are presented in R03-G03-04 and later.
- **Limits:** 24 prisms, 12 prisms per path, 6 junctions, 32 neighbour pairs; one judgement computes at most 3 · 13
  hues, 6 chord tests of 12 roots and 32 + 3 · 12 neighbour tests, integer work far under a millisecond. This is
  measured, not asserted. The judgement digest of FR-R03G0301-011 enumerates every setting and is defined only for
  levels of at most 4,096 settings (none for larger ones), so its work is bounded too.

## Counterexamples (real cases the rules must catch)

1. **Hue as an angle in floating point.** A voice at hue 11 shifted by 1 is computed as 330° + 30° = 360°; a value
   just under 360° rounds to hue 11 instead of 0, and the chord {0, 4, 7} is missed. Hue steps are integers in Z_12,
   so 11 + 1 is exactly 0.
2. **A chord matched in voice order.** Voices A, B and C carry 7, 0 and 4: a test that demands A = root, B = root + 4,
   C = root + 7 calls this C major unsounded. The spatial chord is a set, so {7, 0, 4} = {0, 4, 7} is sounded.
3. **The renderer as judge.** A bloom-blurred frame shows two neighbouring tubes in almost the same colour and the eye
   accepts the chord, but the CPU hues are 3 and 3. The win is decided only by the CPU predicate, so the level is
   `blocked(.conflict)`, never solved.

## Rejection as a duplicate

This feature is rejected if an existing Round 3 experience module already provides Prism Symphony rules. None exists.
It never adds a second puzzle contract, fingerprint or hue kernel: the hue ring and chords are added once, in
VisualCore, for every later chromatic game. It is distinct from:

- Harmonic Helix (R03-G01) and Ripple Clockwork (R03-G02): continuous geometry over time; here there is no geometry or
  time in the truth, only hue steps;
- Hue Compass (R02-G04): a continuous hue angle points to a hidden target; here hues are discrete and form chords;
- Color Alchemy Spires and Gradient Locksmith (R03-G05, G06): there each beam or wheel matches its own target hue;
  here three voices are coupled through shared prisms and judged together as chord sets, transposition-invariant at
  "any root" junctions.

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- The host tests pass, and so do the simulator package tests of the Core and of the shared kernel (fingerprints and
  judgement digest on both runtimes), each with run-check evidence.
- CI runs the new target.
- The VisualCore API baseline and documented-API checks pass.
- The reference regression in two chunks passes.
- The gate is sealed and recorded.

## Proposed files (not yet built)

- A shared hue-ring and chord source in a VisualCore module, with its tests and README rows (module chosen by the plan).
- `Packages/ExperiencesRound03/Package.swift`: targets `PrismSymphonyCore` and `PrismSymphonyCoreTests` added.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyLevel.swift`: the level, its encoding, validation and
  errors.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyField.swift`: voice hues, junction and neighbour tests,
  and the judgement.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyPlay.swift`: actions, rejections, play, undo, redo and
  restart.
- `Packages/ExperiencesRound03/PrismSymphony/Core/PrismSymphonyPuzzle.swift`: the `PuzzleRules` conformance.
- Tests in `Packages/ExperiencesRound03/PrismSymphony/CoreTests/`.
- `.github/workflows/ci.yml`: unchanged unless the round-three host job filters by name.

## Assumptions

- Round 3 game modules live in `Packages/ExperiencesRound03`, one folder per game; R03-G03 joins Harmonic Helix and
  Ripple Clockwork there. It is linked into the app only from R03-G03-10 as a candidate and integrated at X-R03-G03.
- Twelve hue steps are distinguishable with the glyph code; colour alone is never required.
- Source provenance:
  - `docs/archive/planning/rounds/round3.md` lines 3233–4297: the design, the level manifest, the scenarios and the
    prompts.
  - `docs/catalog/experience-catalog.json`: R03-G03.
  - Auto-Creator.md section 9.1, the R03-G03 card.
