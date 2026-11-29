# Feature Specification: R02-G24-05 — Crystal Quarry: progression and player teaching

**Feature Branch**: `535-crystal-quarry-progression-and-player-teaching` (spec directory only; work on `main`)

**Created**: 2026-11-29

**Status**: Clarified

**Ledger gate**: R02-G24-05 (migration ledger, game feature of experience R02-G24) · ID namespace FR-R02G2405-###,
SC-R02G2405-###, T-R02G2405-###

**Input**: User description: the archived R02-G24-05 `/speckit-specify` prompt (round2.md), verbatim in the invocation:
"Provide tutorial hints, pacing, goals and meaningful premium content" for Crystal Quarry (player mechanic: "Choose
fracture paths to reveal a target gem network in rock"), with the canonical overrides of ADR-0009 and Auto-Creator.md
sections 19 and 21.

Canonical overrides:
- **Feature directory and ids:** `specs/535-crystal-quarry-progression-and-player-teaching`; FR-R02G2405-###,
  SC-R02G2405-###, T-R02G2405-###.
- **Packaging (ADR-0009):** teaching and progression live in the experience `r02-g24.crystal-quarry` (a registered
  candidate since R02-G24-03) inside the one app. No app target, bundle identifier, XcodeGen scheme or store listing.
- **Superseded parts of the source prompt:** price, "no IAP" and "meaningful premium content": Crystal Quarry is free
  (catalog tier `free`), so every level is playable without payment; the Round 2 lock and the per-round device
  campaign; "content count 86" is a milestone figure (the 100 certified levels of R02-G24-02 stand); the paths
  `Apps/CrystalQuarry` and `Packages/GameModules/CrystalQuarryCore` (the experience lives in
  `Packages/ExperiencesRound02/CrystalQuarry`). **Device-only items:** none beyond the device campaign after
  ImplementationLock-100 (any device check is a `{device}` task). **Owner-only items:** none.
- **Shared features used:** R02-F23 (puzzle contract: hints, failure explanation), R02-F24 (progression, difficulty
  bands), R02-F26 (accessible text), and the kernel, content, adapter, renderer and gestures of R02-G24-01 … 04.
- **Model:** feature 525 (Erosion Painter's progression and teaching, as implemented in `ErosionPainterHints` and
  `ErosionPainterProgress`): hints from the current state with the certified plan first and a bounded search second, a
  state-derived tutorial, failure text in the kernel's words, progress and stars against the certified action count,
  daily and practice modes and the snapshot migration 1 → 2.

## Clarifications

### Session 2026-11-29

Answered autonomously under the owner's standing delegation, safest well-supported option each time, following feature
525's answers (Erosion Painter, as built in `ErosionPainterHints` and `ErosionPainterProgress`) where the games agree.
Facts checked in code and content (read-only, 2026-11-29):

- **Kernel (feature 531):** a plan is its splits in plan order and its lifted piece names as a sorted set; a piece is
  named by its first cell in (row, column) order; `select(plane)`, `rotate`, `unsplit` and `unlift(cell)` spend
  nothing and never refund, `split(cell)` (along the selected plane, the level's first plane at the opening) and
  `lift(cell)` spend 1 action each and are the only actions refused `r02-g24.budget`; `commit` spends nothing and ends
  the level, won or failed with `energy(step, plane, piece, cost, energyLeft)`, `cleaved(step, seam)`,
  `carried(piece, node)`, `collapse(piece)` or `buried(node)` (codes energy, gem, gem, collapse, buried); undo works in
  playing and failed (it takes the commit back), redo in playing (a redo after that undo commits again to the same
  failure), a won play is final; the level gives words for cells, nodes, seams, steps, failures and progress
  (`cellDescription`, `nodeDescription`, `seamDescription`, `stepDescription`, `failureDescription` — "split 2: falling
  plane 3 across piece (2, 1) costs 12, above the 9 energy left" —, `progressDescription`); the budget range is 1 … 24
  (`CrystalQuarryLevel.budgets`); cleavage directions read "horizontal", "vertical", "rising", "falling" and a plane
  "falling plane 3" (`CrystalQuarryPlane.words`), a cell "(column, row)".
- **Puzzle and content (features 531, 532):** `CrystalQuarryPuzzle.moves(in:)` lists the legal moves in a fixed order
  (for each plane ascending (direction, offset) a split of each piece ascending by name, then a lift of each piece),
  skipping refused ones and empty with no action left; a move names its plane, never a select; the solver
  (`CrystalQuarrySolver`, work bound 50,000) turns moves into play actions with a `select(plane)` before each split
  whose plane is not the selected one, then `commit`. The 100 stored witnesses (`docs/games/crystal-quarry/levels/
  NNN.witness.json`, read 2026-11-29): certified lengths exactly 2, 2, 3, 3 and 4 planning actions by band (band
  profiles `CrystalQuarryBandProfile.band(1 … 5)`: 5 × 4 to 8 × 6 lattices, 4 … 6 seeds, 3 or 4 planes, one bedrock
  chunk per level); budgets 8 … 19 (8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by band), at least 6 above the certified
  length; levels 1 … 3 carry the tutorial flag (level 1: split (2, 0), lift (2, 0); level 2: split (2, 0), lift
  (2, 0); level 3: select horizontal plane 2, split (0, 0), lift (0, 2)); 55 levels need 59 selects in all; 16 levels
  (16, 21, 22, 26, 27, 36, 37, 56, 61, 66, 76, 81, 86, 87, 91, 96) only lift; the largest solver work is 1,840 (level
  94). Counted with a Python model of the piece rules (it reproduces every witness's `moveSpace` exactly): at most 9,
  10, 13, 14 and 17 legal moves from any plan by band (exhaustively within 3 actions of every opening and on 6,000
  seeded split walks to the budget), and at most 198 distinct plans within 2 actions of any sampled plan (179 from
  an opening, level 94); within 3 actions of an opening up to 1,821.
- **Adapter (feature 533):** `CrystalQuarryExperienceCore` prepares level (seed mod 100) + 1, begun with its kernel
  tutorial dismissed, keeps the lift fraction, the quality tier and committedAt outside the play, declares
  `plane.select`, `plane.rotate`, `cell.split`, `plan.unsplit`, `cell.lift`, `cell.unlift`, `quarry.commit`,
  `play.undo`, `play.redo` and `level.next` (100 wraps to 1; `CrystalQuarryScenarios.nextLevel(after:)` likewise),
  refuses non-whole values `r02-g24.not-whole` and plane indices at or above the plane count `r02-g24.plane`, digests
  `"r02-g24.crystal-quarry.v1"` (level number and play fingerprint) and snapshots `{level, records}` as schema 1; the
  presenter shows one fixed sentence (`CrystalQuarryPresenter.tutorial`) on tutorial levels; the core reads no clock.
- **Daily multipliers in use** (grep of `dailyMultiplier` outside tests in `Packages`, 53 files, 2026-11-29): 7, 11,
  13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89 and 97. 3 is the only prime coprime with
  100 left unused. Seed 2_535 appears nowhere in `Packages`.

- Q: What does a hint suggest, how is it computed and what does each level reveal? → A: from the current state. A won
  play (or `result` after a win) and a play in loading, tutorial or paused have no hint; a failed play's hint (also in
  `result` after a failure) is "Undo the last action or retry the level." While playing: (a) when the current plan
  already wins (`CrystalQuarryRock.report(level, plan:).wins`), the hint is "Every target is exposed, the gems are
  whole and the rock stands: commit the plan"; (b) otherwise, when the current plan equals the plan after the first k
  of the certified witness's m planning moves (k = 0 … m − 1; splits compared in order, lifts as a set — the plan's
  own normal form, each move applied with `CrystalQuarryPuzzle.apply`; the selected plane is ignored) and the actions
  left cover m − k, the suggested step is witness move k + 1 — preceded by `select(plane)` when it is a split whose
  plane is not the selected one, so exact hints from a level's start replay the witness's action list (selects, splits
  and lifts) with no search; (c) otherwise a bounded breadth-first search from the current plan looks for a winning
  plan within min(actions left, 2) planning actions, an action being any legal move of
  `CrystalQuarryPuzzle.moves(in:)` in its fixed order (never select, rotate, unsplit, unlift or a refused step); one
  action is tried before two; every reached plan is judged once (the current one never again); work = plans judged,
  bounded at 2,000 (above 17 + 17 × 17 = 306, the two-action space at the most legal moves counted on any catalog plan,
  and ten times the 198 counted); the first move of the first winning sequence found gives the step (a split's
  `select(plane)` first when needed); when none is found within the actions left or the bound would be exceeded, the
  hint is "No way to win was found in the actions left: undo the last action or retry the level." Level 1 names the
  kind of step ("Choose another cleavage plane", "Split a piece" or "Lift a piece"); level 2 adds where ("Choose a
  falling plane"; "Split a piece in the upper left along a falling plane"; "Lift a piece in the lower right" — the
  piece's name cell: a column below W / 2 is left, a row below H / 2 upper, compared as 2 · column < W and
  2 · row < H); level 3 the exact step ("Choose falling plane 3", "Split piece (2, 1) along falling plane 3", "Lift
  piece (4, 2)", the level's plane and cell words). Hints never change the state, are unlimited, do not affect stars
  and return to level 1 after any change of the play (any accepted action — a select or rotate included —, undo, redo
  or opening). Impact: FR-R02G2405-002, 009; SC-R02G2405-002.
- Q: What does the tutorial show, and when does it advance? → A: on the levels with a tutorial flag (1 … 3), in every
  mode, three instructions in order, each derived from the play's state: (1) `cleave` — "Cleave the rock: choose a
  cleavage plane (Plane or Rotate), pick a piece and press Split; the ghost fracture shows the cut and its energy
  cost" — it advances once a split or a lift has been accepted (so a lift alone also advances it); (2) `lift` — "Lift
  loose pieces to expose the target gems: pick a piece and press Lift; keep critical gems whole and every other piece
  supported — a hint shows what to do next" — it advances once a second split or lift has been accepted in this
  opening (counted as for the stars, undone ones included) or the level ends; (3) `recover` — "Press Commit to break
  the rock along the plan. Too little energy, a cleaved critical seam, a critical gem carried away, an unsupported
  piece or a buried target fails it: undo and try another plan" — until the level ends. Any step goes to `done` when
  the level ends (a won or failed commit, or a redo that commits again). `tutorial.dismiss` ends it for that opening;
  select, rotate, unsplit, unlift, undo and redo never move it (a redo only by ending the level), never back. The step
  text replaces `CrystalQuarryPresenter.tutorial`. Scripted witness plays of levels 1 … 3 go cleave → lift → recover →
  done. Impact: FR-R02G2405-001; SC-R02G2405-001.
- Q: How is a failure explained, and what do the stuck and retry texts say? → A: from the play's failure in the level's
  own words (`failureDescription`), its first letter capitalised, then ". " and "Undo the last action or retry the
  level.": energy — "Split 2: falling plane 3 across piece (2, 1) costs 12, above the 9 energy left. …" (the split
  numbered from 1, its plane, the piece, the cost and the energy left before it, numbers written by
  `crystalQuarryNumber`, which writes a true minus sign); cleaved — "Split 1 crosses critical seam (3, 2) to (4, 2). …";
  carried — "Lifting piece (2, 1) carries critical gem (3, 2) away. …" (the gem named by its kind's words: "critical
  gem", "target gem" or "gem"); collapse — "Piece (0, 4) unsupported. …" (the first unsupported piece by name); buried —
  "Target (5, 3) buried. …" (the first buried target in (row, column) order). The stuck text "No way to win was found in
  the actions left: undo the last action or retry the level." is shown at every hint level, and with no action left the
  search depth is 0 so only the commit hint or the stuck text can result; the retry text "Undo the last action or retry
  the level." is a failed play's hint. Each text appears as wrapping panel text. Impact: FR-R02G2405-003, 008, 010;
  SC-R02G2405-003.
- Q: What are the goals, star rules, daily level and practice budget? → A: actions spent for stars count every accepted
  split and lift record of the play, undone ones included (an undo does not refund effort; select, rotate, unsplit,
  unlift, commit, undo and redo records never count): 3 stars when at most the certified witness's length (2, 2, 3, 3
  or 4 by band), 2 when at most that + 2, else 1 (2 stars always fit, as every budget is at least 6 above the
  length). Per level the best (least) actions spent of a won campaign or daily play and its stars; a better result
  replaces a worse one, never the reverse. The five bands of 20 are shown as "Band b of 5" with the goal ("Win in at
  most k actions for 3 stars", k the certified length) and the best result ("Best: s of 3 stars" or "Best: not won
  yet"). The daily level is (days from 2026-01-01 to the given calendar date × 3) mod 100 + 1, negative day counts
  wrapped into 0 … 99, on the proleptic Gregorian calendar in integer arithmetic (3 is coprime with 100, so 100
  consecutive days visit every level once, and differs from every other multiplier in use); known values:
  2026-01-01 → 1, 2026-01-02 → 4, 2026-11-29 → 97, 2027-01-01 → 96, 2025-12-31 → 98, 2028-02-29 → 68,
  2036-12-31 → 52. The date reaches the core as `mode.daily [year, month, day]` (years 1 … 9999; an impossible date
  such as 2027-02-29 is refused `r02-g24.date`; a non-whole value `r02-g24.not-whole`); daily play follows campaign
  rules (a daily win records that level's best result and stars) but opens no level, and a daily level still locked in
  the campaign is playable without being opened. `mode.practice` replays the current level fresh with the budget
  raised to the kernel's maximum 24 (`CrystalQuarryLevel.budgets.upperBound`) on a copy of the level; practice never
  awards stars or opens levels. `mode.campaign` returns the current level fresh in campaign mode (the frontier level
  when the current one is not open). Choosing a level or a mode starts a fresh play (records dropped, the level's first
  plane selected, lift fraction 0, the tutorial at its first step on levels 1 … 3). Impact: FR-R02G2405-004, 005, 006,
  009; SC-R02G2405-004.
- Q: How are levels locked, how is progress versioned and refused, and how is it tested? → A: level 1 is open; a
  campaign win (the play reaching `won` on an accepted `quarry.commit` or redo) opens the next level (up to 100);
  locked means not yet unlocked, never paid for. `level.select [1 … 100]` opens an open level fresh in campaign mode
  and refuses others `r02-g24.locked`; `level.next` moves to the next open level in campaign mode and is refused
  `r02-g24.locked` when there is none (100 no longer wraps to 1, so `level.next` from level 100 is always refused;
  `CrystalQuarryScenarios.nextLevel(after:)` follows); a fresh opening of level N (prepare, reset) has levels 1 … N
  open and nothing won. Progress and the mode are part of the experience state and its digest (domain
  `"r02-g24.crystal-quarry.v2"`: level number, play fingerprint, progress, mode); the tutorial step is snapshotted but
  not digested; the hint level is presentation (held by the presenter, its search off the main actor with a generation
  counter so a stale search never owns the hint), as are the lift fraction, the preview, the orbit and the inspected
  cell. The snapshot payload becomes schema 2 (`{"level", "mode", "progress", "records", "tutorial"}`, sorted keys,
  the mode `{"mode": "campaign" | "practice"}` or `{"level": n, "mode": "daily"}`) with a migration from schema 1: no
  won levels, levels 1 … the restored level open, campaign mode, the tutorial at its first step (`cleave` on levels
  1 … 3, else `done`), the records replayed exactly; a damaged payload, a level or frontier outside 1 … 100, a result
  with stars outside 1 … 3 or actions below 1, an unknown mode or tutorial step or a daily mode naming another level
  throws `.damaged`, a level outside 1 … 100 `.levelNumber`, a trace the kernel refuses `.kernel`; a newer envelope is
  refused by the engine. New reason codes `r02-g24.locked` (level not yet open, or no next open level) and
  `r02-g24.date` (impossible date), logged as the presenter logs refusals and said in words in the panel;
  `r02-g24.not-whole` covers the new controls' values. New controls: `level.select [n]`, `mode.campaign`,
  `mode.practice`, `mode.daily [year, month, day]`, `tutorial.dismiss`. Tests (host, deterministic, `SeededRandom`,
  explicit types and plain loops, each under 10 s asserted locally only): hints — per band of 20 every opening's hint
  plan is the witness, exact hints re-asked after every action then the commit win with the certified length; 200
  seeded reachable states (seed 2_535 + group, 8 × 25: 0 … 4 random legal actions, selects included, from a random
  certified opening, sometimes one undone) get a hint the kernel accepts (stuck only when an independent brute force
  over min(actions left, 2) finds no win) with work ≤ 2,000; failures — 500 seeded failures (seed 2_535 + 100 +
  quarter, 4 × 125, every fifth aimed at one of the five causes in turn) cover energy, cleaved, carried, collapse and
  buried in every quarter with their true step, plane, piece, seam, node, cost and energy and the texts written here;
  progress — the tutorial on levels 1 … 3, 500 seeded (seed 2_535) step walks never moving back, the star edges, a
  100-level progress script, every date 2026-01-01 … 2036-12-31 against an independent day count; migration — a
  schema-1 snapshot of every level 1 … 100 (from the stored witnesses), schema-2 round trips reproducing the digest and
  every malformed payload refused. The existing tests that may change are only those naming the digest domain, the
  snapshot schema, the declared controls (10 → 15, and the scenario manifest's control list), `level.next`'s wrap and
  the single tutorial sentence. Impact: FR-R02G2405-004, 006, 007, 010; SC-R02G2405-004, 005, 006.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Learn by playing (Priority: P1) 🎯

On the first levels a new player sees one short instruction at a time — choose a cleavage plane (or draw a stroke) and
split a piece, watch the ghost fracture and its energy cost, lift loose pieces to expose the target gems while keeping
critical gems whole and the rock supported, then commit — each advancing when done, and can dismiss them.

**Why this priority**: planning a whole cut-set before anything moves, with energy, critical seams and support all
judged only at the commit, is unfamiliar; without teaching the first levels are guesswork.

**Independent Test**: scripted players following each instruction on the tutorial levels win.

**Acceptance Scenarios**:

1. **Given** level 1 has just opened, **When** the player follows each instruction in turn, **Then** each instruction
   advances only after its action is accepted and the level ends won.
2. **Given** an instruction is shown, **When** the player dismisses the tutorial, **Then** no further instruction is
   shown in that opening and play continues unchanged.
3. **Given** the tutorial is at `lift`, **When** the player undoes the last action, **Then** the instruction stays at
   `lift`.
4. **Given** the tutorial is at `cleave`, **When** the player only selects or rotates a plane, **Then** the instruction
   stays at `cleave`.

### User Story 2 - A hint when stuck (Priority: P1)

A stuck player asks for a hint and gets progressively more specific help — which kind of step (choose another
cleavage plane, split a piece or lift a piece), then roughly where (the plane's direction, the piece's part of the
slab), then the exact plane and cell — so that the level can still be won within the actions left.

**Why this priority**: predicting which cut-set exposes every target without crossing a critical seam, carrying a
critical gem away, leaving rock unsupported or running out of energy is hard to do in the head; a hint keeps the
player moving.

**Independent Test**: on every certified level, following exact hints from the start wins within the budget.

**Acceptance Scenarios**:

1. **Given** any certified level at its start, **When** the player follows exact hints only and then commits,
   **Then** the level is won with the certified number of planning actions (splits and lifts).
2. **Given** a state from which no win was found in the actions left, **When** a hint is asked, **Then** it says so and
   suggests undo or retry.
3. **Given** the current plan already wins, **When** a hint is asked, **Then** it says to commit.
4. **Given** a hint at level 2, **When** the player makes any change, **Then** the next hint request starts at level 1.

### User Story 3 - Understand a failure (Priority: P1)

After a commit that ran out of energy, cleaved a critical seam, carried a critical gem away, left a piece unsupported
or left a target buried, the player is told exactly what went wrong — which split, plane, piece, seam, gem or target,
the cost against the energy left — and offered undo or a retry.

**Why this priority**: the commit judges the whole plan at once; without words the player cannot see which step to
change.

**Independent Test**: every failure explanation names the true step, plane, piece, seam, node, cost and energy.

**Acceptance Scenarios**:

1. **Given** a commit that fails `energy`, **When** the result is shown, **Then** the text names the split, its plane,
   the piece, the cost and the energy left before it, and offers undo or retry.
2. **Given** a commit that fails `gem` by a carried critical gem, **When** the result is shown, **Then** the text names
   the lifted piece and the gem it carries away.
3. **Given** a commit that fails `buried`, **When** the result is shown, **Then** the text names the first buried
   target.

### User Story 4 - Progress, daily and practice (Priority: P2)

Levels open in order; each records its best result and stars against the certified action count; a daily level comes
from the date; practice relaxes the budget without affecting progress.

**Why this priority**: pacing across 100 levels in five bands and a reason to return.

**Independent Test**: scripted progress through 100 levels obeys the unlock, star, daily and practice rules.

**Acceptance Scenarios**:

1. **Given** only level 1 open, **When** level 3 is selected, **Then** it is refused `r02-g24.locked` and nothing
   changes.
2. **Given** a campaign win of level k in the certified count, **Then** level k records 3 stars and level k + 1 opens.
3. **Given** `mode.daily [2027, 2, 29]`, **Then** it is refused `r02-g24.date`.
4. **Given** a practice win, **Then** no stars are recorded and no level opens.
5. **Given** a schema-1 snapshot of level 7, **When** it is restored, **Then** levels 1 … 7 are open, nothing is won,
   the mode is campaign and the play replays exactly.

### Edge Cases

- **A hint after the level is won or failed:** a won level has no hint; a failed one suggests undo or retry.
- **A hint when the current plan already wins:** it says to commit.
- **A hint off the certified plan's way:** a plan that is not the plan after a prefix of the certified moves (splits
  compared in order, lifts as a set) falls to the bounded search.
- **A hint with the wrong plane selected:** the suggested step is the plane's selection first (it spends nothing),
  then the split; the selection alone never makes a plan "off the way".
- **A plan holding a harmful split or lift:** the search only adds splits and lifts, never suggests unsplit, unlift or
  rotate; when no completion wins in the actions left, the stuck text says to undo or retry.
- **A hint with no action left:** the search depth is 0, so only "commit" or the stuck text can result.
- **A hint search that would run long:** bounded by counted work (a stated number of plans judged); it never stalls a
  frame.
- **A refused step (off the lattice, bedrock, a lifted piece, a repeated split, an empty side, no action left):** never
  suggested (only the puzzle contract's legal moves are tried).
- **Levels whose certified plan only lifts** (16 catalog levels, none of levels 1 … 3): hints suggest lifts only and the
  tutorial, where shown, still advances on a lift.
- **A locked level, no next open level or an impossible date:** refused with a named reason (`r02-g24.locked`,
  `r02-g24.date`) and nothing changes.
- **Practice and daily results:** never open levels; practice never awards stars.
- **A daily level still locked in the campaign:** playable as the daily level without opening it.
- **Tutorial in practice or daily mode:** shown on the tutorial levels in every mode, with the same steps.
- **An older saved state without progress:** restored with levels 1 … its level open and campaign mode.
- **Level 100 won in the campaign:** no further level opens and `level.next` from level 100 is refused
  `r02-g24.locked` (the adapter's wrap from 100 to 1 ends); every open level stays selectable with `level.select`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R02G2405-001**: Levels with a tutorial MUST show one instruction at a time, derived from the current state, that
  advances when the player performs it (an accepted split or lift; selecting or rotating a plane, unsplit and unlift
  never advance it), never moves back on undo or redo and can be dismissed; instructions never block or perform
  actions.
- **FR-R02G2405-002**: A hint MUST be available in three progressive levels, computed from the current state — the
  certified plan's next step while the play is on its way, otherwise a bounded search — so that following the exact
  hints from the start of every certified level, then committing, wins within its budget; a suggested step is the next
  play action (a plane selection before a split on an unselected plane, a split or a lift); from a state where no win
  is found it says so and suggests undo or retry. A hint never changes the state, is unlimited, does not affect stars
  and returns to its first level after any change of the play.
- **FR-R02G2405-003**: A failure MUST be explained in accessible text in the kernel's words (`failureDescription`)
  naming its cause (energy: the split, its plane, the piece, the cost and the energy left; gem cleaved: the split and
  the critical seam; gem carried: the lifted piece and the critical gem; collapse: the unsupported piece; buried: the
  first buried target), with undo and retry offered.
- **FR-R02G2405-004**: Progress MUST follow defined rules: the first level open, a campaign win opens the next, the five
  difficulty bands of 20 shown, a goal (the certified plan length: 2, 2, 3, 3 or 4 planning actions by band) and a
  result (1 … 3 stars by planning actions spent) per level, the best result kept.
- **FR-R02G2405-005**: A daily level MUST be a deterministic function of the local calendar date with a stated
  multiplier; a practice mode MUST raise the budget to a stated value without affecting progress.
- **FR-R02G2405-006**: All 100 levels MUST be playable without payment, advertising, accounts or network.
- **FR-R02G2405-007**: Progress, the mode and the tutorial step MUST be part of the experience snapshot, schema 2, with
  a migration from schema 1; progress and the mode are digested (domain v2), the tutorial step and every presentation
  value (lift fraction, preview, orbit, inspected cell, hint level) are not; refusals carry named reason codes
  (`r02-g24.locked`, `r02-g24.date`, `r02-g24.not-whole`, `r02-g24.plane`, the kernel's codes); new public names are
  documented; the reference regression passes.
- **FR-R02G2405-008**: The tutorial instruction, the hint and the failure explanation MUST appear as wrapping text in
  the control panel on iPhone and iPad, never over the slab, with a labelled hint button, mode buttons and a list of
  open levels with their bands and stars as buttons, each with an accessibility label, value and identifier; nothing
  relies on colour or glow alone.
- **FR-R02G2405-009**: Hints, tutorial steps, stars, the daily level and the migration MUST be deterministic, integer
  only and free of any clock or random source; the hint search's work MUST be counted and bounded, never timed.
- **FR-R02G2405-010**: Refused progression actions MUST be logged by reason code as the presenter already logs
  refusals, and the panel MUST say why in words.

### Key Entities

- **Tutorial step**: `cleave`, `lift`, `recover`, `done`; the instruction for the current state and its order.
- **Hint**: level 1 … 3, the suggested step (a plane selection, a split of a piece on a plane, a lift of a piece), or
  the commit, the stuck text or the undo-or-retry advice.
- **Failure explanation**: the cause (energy, gem cleaved, gem carried, collapse, buried) with the split, plane, piece,
  seam, node, cost and energy, as text.
- **Progress**: won levels with best planning actions spent and stars, the open frontier; the mode (campaign,
  practice, daily).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R02G2405-001**: On the tutorial levels, scripted players following each instruction win, and every instruction
  matches the state it was shown in.
- **SC-R02G2405-002**: For all 100 certified levels, following exact hints from the start and then committing wins
  with the certified number of planning actions; for 200 seeded reachable states every exact hint is an action the
  rules accept, and every hint computation stays within its stated work bound.
- **SC-R02G2405-003**: Every failure explanation in 500 seeded failures, covering all five failures (energy, cleaved,
  carried, collapse, buried), names the true step, plane, piece, seam, node, cost and energy left.
- **SC-R02G2405-004**: Scripted progress through 100 levels obeys the unlock, star, daily and practice rules; the daily
  level for every date 2026-01-01 … 2036-12-31 lies in 1 … 100 and is stable, and every 100 consecutive days visit each
  level exactly once.
- **SC-R02G2405-005**: A schema-1 snapshot of every level 1 … 100 restores under schema 2 by the migration rules; a
  schema-2 round trip reproduces the digest; every malformed payload is refused.
- **SC-R02G2405-006**: Existing tests pass, apart from the named assertions this feature changes; the reference
  regression passes 7 of 7; each new test finishes under 10 s on the host (asserted locally only, never on CI).

## Assumptions

- Saving progress to disk is R02-G24-07; announcements, haptics and sound are R02-G24-06.
- The kernel's tutorial stage stays dismissed by the adapter; the tutorial steps become the experience's own state.
- The certified plan of each level (the R02-G24-02 witness's actions without the commit: its selects, splits and
  lifts) is available to the adapter and the presenter.
- Observability: refused progression actions are logged by reason code.
- Accessibility: every new text is plain, ordered and available to VoiceOver as panel text; system accessibility audits
  wait for device testing.

## Traceability

| Source deliverable | Requirement |
|---|---|
| Tutorial hints | FR-R02G2405-001, 002 |
| Pacing (bands, unlocks) | FR-R02G2405-004 |
| Goals and results | FR-R02G2405-004 |
| Meaningful content (all 100 levels, free) | FR-R02G2405-004, 006 |
| Failure explanation | FR-R02G2405-003 |
| Daily and practice modes | FR-R02G2405-005 |
| Schema migration, error handling | FR-R02G2405-007 |
| Deterministic tests | FR-R02G2405-009; SC-R02G2405-001 … 005 |
| Observability | FR-R02G2405-010 |
| Accessibility | FR-R02G2405-008 |
| Copyright and originality | Negative requirements |
| Nonfunctional (bounded work, timing, regression) | FR-R02G2405-009; SC-R02G2405-002, 006 |

## Negative Requirements / Excluded scope

- All text and rules are original; no new art, model or shader (the existing code-drawn slab, seams, gems and ghost
  fractures are unchanged); no advertising, account, network or payment path; no device run before
  ImplementationLock-100; no availability before X-R02-G24; persistence to disk, sound and announcements are later
  features of R02-G24.
