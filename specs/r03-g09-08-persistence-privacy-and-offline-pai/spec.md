# Feature Specification: R03-G09-08 — Polar Waveglass: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g09-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-22

**Status**: Draft

**Ledger gate**: R03-G09-08 (migration ledger, game feature of experience R03-G09) · FR-R03G0908-###,
SC-R03G0908-###, T-R03G0908-###

**Input**: the archived R03-G09-08 `/speckit-specify` prompt with the canonical overrides of the invocation. Product
intent: "Tune radial and angular wave modes to turn a disk into an iris pattern." Feature contract: "Version profiles,
local save and migration; no ads, IAP, subscriptions, image-model dependency or mandatory network." Math basis:
u(t) = Σ A_i sin(ω_i t + φ_i) with quantized frequency ratios and phases (here each lens's petal count and amplitude
from its allowed list and its twist in whole 15° steps); solver basis: bounded integer enumeration of every setting
with an exact judgement of the rim's crests, gate windows and shard sweeps.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G09 inside the single VisualCore app: sources go to the existing Polar
  Waveglass targets of `Packages/ExperiencesRound03`; no app target, bundle identifier, scheme or store listing. The
  app links the experience and registers it in the catalog only at its integration gate X-R03-G09.
- **Money.** The source's "no IAP" is replaced by the app's one rule: Polar Waveglass is a premium experience,
  unlocked by the shared USD 1.99 non-consumable through the shared purchase controller (tier `premium`). The game
  itself never asks the store, never shows a price and never takes a payment; the app shell refuses to open it without
  the entitlement. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Shared pieces, reused unchanged:** the experience core contract and its conformance checks, the shared state store
  (one save per experience, atomic replace, quarantine of an unreadable save, "newer schema" refusal), the migration
  chain, the digest builder, the shared level progress (here `PolarProgress` of R03-G09-07), the load-once catalog
  cache `BundledCatalogCache`, and the puzzle save and session family of R03-G02-08 … R03-G08-08: `TraceableAction`,
  `ActionTrace`, `KeptSolution`, `KeptSolutions` with the 64-action bound and its replay check and reconciliation,
  `SolutionWatch` ("Step p of n"), `StrictJSON`, `PuzzleCodePrefix`, `PuzzleSaveRefusal`, `PuzzleRuleCode`,
  `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSave<Game>` over `PuzzleGame` (with its per-game `maxSaveBytes`,
  default 65,536), `PuzzleSession<Game>` over `PuzzleSessionGame`, `PuzzleWatching`, the `PuzzleMoveResult`
  initializer lifted at R03-G08-08, the shared puzzle experience core and restore verdict, `GuideSettings.jsonObject`
  and `SourcePrivacyAudit` in test support.
- **Shared pieces, lifted (owner ruling of 2026-12-03, maximal reuse).** Any part of the save, restore or experience
  core that Polar Waveglass would otherwise copy from Phase Prism's R03-G08-08 files (`PhasePrismSolutions.swift`,
  `PhasePrismSave.swift`, `PhasePrismExperienceCore.swift`, the restore check in `PhasePrismPlay.swift`) becomes a
  shared VisualCore piece (proposal; the exact split is a plan decision, made by the round-three copy check). The
  earlier games adopt a lifted piece with their save bytes, digests, refusal codes and every test unchanged; where a
  shared form would change one of their bytes, that part stays in the game. The plan's copy check found one such piece
  (L1): the walk-parity rule of Phase Prism's restore check, lifted as `RingTurns.holds` and adopted by Phase Prism.
- **Device-only items:** a real app termination and relaunch on D1–D3, and the airplane-mode completion check, after
  ImplementationLock-100. **Owner-only items:** none (no store, signing or account step is needed for this feature).
- **Prior completions (traceability, the last two):**
  - R03-G09-06 (pass 2026-12-11): touch and spatial interaction — sweeping a lens's twist, petal or amplitude dial to
    step it with a live preview, tap and depth picking of dials, crests, gates and shards, the bounded orbit camera,
    the highlight variants, the 16-key keyboard map and the VoiceOver elements; 43 pointer transcripts with their
    pinned interaction digest.
  - R03-G09-07 (pass 2026-12-22): the four-step tutorial and idea cards, `PolarProgress` (the shared level progress
    with Polar's rules: ids "pw-001" … "pw-100", 5 bands of 20, schema 1, canonical JSON, six pinned SHA-256
    digests), the level list, status sentences, the hint ladder over the solver witness, the gate hints, the seven
    colour-independent clue kinds and the comfort mapping.

## Clarifications

Facts checked read-only in the committed code on 2026-12-22 (they are the ground the requirements below stand on):

- `PolarWaveglassPlay` has `init(level:)` and `mutating func apply(_:) -> Result<Outcome, ActionRejected>` only. It
  has no restoring initializer, and its undo and redo history (`SnapshotHistory`) is private. Its public state is
  `level`, `setting`, `moves`, `tick` (an optional: nil before the first accepted action), `outcome`, `canUndo`,
  `canRedo` and `fingerprint`.
- A dial step (`step(control:direction:tick:)`, control `lens<i>.petals`, `lens<i>.amplitude` or `lens<i>.twist`)
  moves the petal count or amplitude to the next or previous value of its sorted allowed list, wrapping, or the twist
  one spoke on the ring of 24 (`PolarWaveglassRim.stepped`, over the shared `RingTurns`). Each step costs one move;
  undo, redo, restart and commit are free. Undo and redo restore an earlier (setting, moves) snapshot; restart returns
  to the start setting with 0 moves (always accepted while play is open).
- A commit judges the setting with `PolarWaveglassRim.judge`: `solved` ends the play solved, `impossible` (a certified
  impossible level) ends it impossible, a `gateMissed`, `crestOutsideWindow`, `strayCrest` or `shardCrossed`
  judgement leaves it open as `failedCommit <judgement>` with the setting, moves and history unchanged. There is no
  "out of moves" outcome: a play with every move spent stays open; a commit there is still judged.
- An ended play (solved or impossible) refuses every action as `levelEnded`. Then an action with a negative tick or a
  tick not above the last accepted tick is refused `staleTick` (the first action may carry any tick ≥ 0); a control
  that names no dial of the level is `unknownControl`; a direction other than ±1 is `badDirection`; a dial with one
  allowed value or a twist that is not adjustable is `fixedDial`; a step with every move spent is `budgetExhausted`;
  undo and redo with nothing to restore are `nothingToUndo` and `nothingToRedo`.
- `PolarSetting` holds `petals`, `amplitudes` and `twists`, one per lens, and is `Codable`. The play's fingerprint
  covers the level fingerprint, the three lists, the moves and the outcome's canonical text (`open`,
  `failedCommit <judgement>`, `solved`, `impossible`, the judgement as `gateMissed:<g>`, `crestOutsideWindow:<g>,<r>`,
  `strayCrest:<s>,<r>` or `shardCrossed:<k>,<lo>,<hi>`) and leaves out the last tick.
- `PolarWaveglassAction` is `Codable` (synthesized, for example
  `{"step":{"control":"lens0.twist","direction":-1,"tick":1}}`, `{"commit":{"tick":3}}`).
- `PolarWaveglassRim.dialSteps(_:from:to:)` gives the fewest dial steps between two settings of a level: the sum over
  the adjustable dials of the ring distance (petals and amplitude between their positions in the allowed list, a ring
  of |allowed| entries; twist on the ring of 24); nil when a setting has the wrong shape, a value outside its list or
  0 … 23, or a fixed dial that differs.
- The catalog has 100 levels "pw-001" … "pw-100" in 5 bands of 20: 1 … 4 lenses (196 in all), 246 adjustable dials
  (65 petal, 85 amplitude, 96 twist), allowed petal lists of 1 … 3 and amplitude lists of 1 … 4 values (66 adjustable
  dials have an odd ring: a list of 3 values), 1 … 6 gates, 0 … 8 shards (79 levels have shards), budgets 5 … 14 (745
  in all), witnesses of 1 … 12 steps (465 in all: 353 twist, 67 amplitude, 45 petal steps) with 2 … 4 moves to spare,
  and no certified-impossible level.
- The R03-G09-07 progress is `PolarProgress` (the shared `LevelProgress` with prefix "pw-", 100 levels, 20 per band).
  It has schema 1, canonical JSON, a `last` opened level and typed decode errors. The hint ladder is
  `PolarGuideFeedback.hint(level:play:ladderLevel:budget:)` over the shared `HintLadder`.
- Phase Prism's save (R03-G08-08) is `PuzzleSave<PhasePrismGame>` with the shared 1 → 2 step; its play stores
  `lastTick` as an integer (Phase Prism's play has no "no action yet" tick), and its restore check
  `PhasePrismPlay.restoreCheck(level:state:)` is a closed form with a parity rule, used by `init?(level:restoring:)`.

Decisions (taken autonomously under the owner's standing delegation: the safest well-supported option and Phase
Prism's R03-G08-08 decisions where the game does not differ):

- **Save form.** The payload is schema 2: one JSON object with sorted keys `{"kept", "level", "play", "progress",
  "settings"}`, built with the shared `PuzzleSave` envelope:
  - `level`: the open level id ("pw-001" … "pw-100").
  - `play`: `{"aided", "amplitudes", "lastTick", "moves", "outcome", "petals", "twists"}`, with the outcome in its
    canonical text and `lastTick` an integer or `null` (no action accepted yet).
  - `progress`: the R03-G09-07 progress object.
  - `kept`: an array sorted by level id of `{"actions", "level", "moves"}`.
  - `settings`: `{"clues": "system"|"on"|"off", "tutorial": true|false}`.

  The digest domain is `"r03-g09.polar-waveglass.v2"`. It covers, in order: the level id, the play fingerprint, the
  aided flag, the progress digest and the kept solutions. Rejected: storing the scene, camera, sweep preview, shimmer
  phase, celebration or selection (presentation, not truth); a `Codable` dump of the play (not canonical, and it would
  carry the undo and redo history). Impact: FR-001, FR-004.
- **Stored outcome.** Valid only when it is the outcome a commit at that setting would give, or `open`: `open` for any
  valid setting; `failedCommit <judgement>` only when the judgement at that setting is exactly that judgement (kind and
  numbers); `solved` only when the judgement is `solved`; `impossible` only when it is `impossible`. Anything else is
  an outcome mismatch. Rejected: trusting the stored outcome (a hand-edited save could claim a solve). Impact: FR-002;
  counterexample 1.
- **Valid setting.** One petal count, amplitude and twist per lens; each petal count and amplitude in its lens's
  allowed list (so a one-value list keeps its only value); each twist in 0 … 23, and a twist that is not adjustable at
  its start value. Every such setting is reachable (each dial wraps on its own ring). Anything else is an invalid play.
  Rejected: accepting a setting the rules cannot reach. Impact: FR-002; counterexample 2.
- **Valid moves (closed form: Session 2026-12-22, question 1).**
  0 ≤ moves ≤ budget and moves ≥ d = `dialSteps(start, setting)`. The excess moves − d is even, or it is odd and some
  adjustable dial with an odd ring (an allowed list of 3) can absorb it: going the long way round that dial costs its
  ring size minus twice its own distance more, so an odd excess needs moves ≥ d + min (c − 2δ) over such dials. With
  no adjustable dial, moves = 0. Every snapshot a play holds is its start followed by exactly its moves of ±1 steps
  (undo and redo restore such snapshots, restart returns to the start with 0), so it is never nearer in moves than in
  steps and its parity follows its rings. Rejected: Phase Prism's weaker first form "moves within the budget" (a save
  at the target with 1 move spent on a nine-step level would claim a play no player made). Impact: FR-002;
  counterexample 4.
- **Valid last tick.** `null` only with 0 moves and `open` (no action accepted yet). Otherwise ticks are ≥ 0 and
  strictly rising, one per accepted action, so an `open` play needs last tick ≥ moves − 1 and a play with any other
  outcome (a commit after the moves) needs last tick ≥ moves. Rejected: copying Phase Prism's integer-only form (Polar's
  play has a distinct "no action yet" state that a save must keep, or the first action after a restore at tick 0 would
  be refused `staleTick`). Impact: FR-002; Edge Cases (tick).
- **Migration 1 → 2.** A schema 1 save (the progress alone) opens the progress's `last` level, or "pw-001" when it is
  null, at its start setting with 0 moves, no tick, `open`, not aided, the standard settings and no kept solutions (the
  shared step). Impact: FR-003; US2/AC1.
- **Kept solution.** The effective actions of the winning play since its last restart: the accepted steps not undone,
  in order, then the solving commit, each in the play's synthesized JSON with sorted keys and ticks renumbered 1 … n,
  kept and screened by the shared `KeptSolutions`. Honest traces hold at most 14 steps + 1 commit = 15 actions in this
  catalog; a trace above the shared bound of 64 is dropped on restore. `moves` is the winning state's moves.
  Impact: FR-005, FR-006, FR-011.
- **Save size limit (Session 2026-12-22, question 5; measured exactly by a test).** The shared default of 65,536 bytes
  holds Polar Waveglass: the largest honest save keeps 100 solutions each spending its full budget with the longest
  control name of its level (745 steps and 100 commits), 52,775 bytes of kept solutions by a count over the catalog,
  plus the progress of 100 solved levels and one play, an estimated 57,000 bytes in all. Polar Waveglass declares no
  `maxSaveBytes`. Rejected: a larger per-game limit (a larger limit only widens what a damaged file may hold; the margin
  is about 8 KB). Impact: FR-011; SC-006.
- **Aided flag.** The experience core owns the R03-G09-07 hint ladder: `hint.next` advances it (refused
  `r03-g09.watching` while watching); any accepted step, undo, redo or restart resets its level to 0; the play's aided
  flag is saved as `play.aided` and restored; opening a level starts a new, unaided play; a solve records the level
  unaided only when the play is unaided. The aided flag is in the digest, the ladder level shown is not. Impact:
  FR-001, FR-004, FR-008.
- **Session routing.** Exactly the shared puzzle session's with the prefix `r03-g09`: `level.open n` refused
  `r03-g09.watching` while watching and `r03-g09.locked` when level n is not open, else a fresh unaided play of level n
  (the open level included); `watch.start n` needs a kept solution (else `r03-g09.no-solution`) of any solved level;
  `watch.stop` returns to the play left; a value that is not a whole number is refused `r03-g09.not-whole` first.
  Impact: FR-007, FR-008, FR-012.
- **Proof states.** Every saved state is built from catalog witnesses, contrast moves and named wrong steps, never by
  writing a setting by hand. The restored still is pw-081 after the first 3 steps of its witness (lens 0 twist +1
  three times); the watching still is the last step of pw-041's kept witness solution (two twist steps, a petal step
  and an amplitude step), compared with the solved witness state drawn directly. Impact: US1; SC-001, SC-008.
- **Reconciling restore.** The shared `PuzzleSave` rule: the strict decode refuses a stale kept solution as
  `r03-g09.save.badSolution`; the reconciling decode, which the shell uses, drops and counts it, keeps the level solved
  and replays the survivors. Impact: FR-006; US3/AC4; counterexample 3.

### Session 2026-12-22

Answered autonomously under the owner's standing delegation (recommended option first, existing project patterns),
each checked read-only in the committed code on 2026-12-22:

- Q: In what exact form is "a setting, moves and last tick the rules can reach" checked on restore? → A: In closed form
  against the level alone, in this order: each list's length = lens count; every petal count and amplitude in its
  lens's allowed list; every twist in 0 … 23 (the saved value is not taken modulo 24) and a twist that is not
  adjustable at its start; 0 ≤ moves ≤ budget; d = `PolarWaveglassRim.dialSteps(level, from: level.startSetting,
  to: setting)` (non-nil by the checks before it) with moves ≥ d; with no adjustable dial, moves = 0; the excess
  e = moves − d even, or odd with some adjustable dial whose allowed list has 3 values (the only odd rings: twist rings
  have 24 and lists of 2 or 4 are even) and e ≥ 3 − 2δ (δ that dial's own distance, 0 or 1); the last tick `null`
  only with 0 moves and `open`, otherwise ≥ moves − 1 for `open` and ≥ moves for any other outcome; then the outcome
  check. Every snapshot a play holds is its start followed by exactly its moves of ±1 steps on independent rings, so
  these checks pass exactly when some play reaches the saved state (the plan confirms it by an exhaustive search of
  every reachable (setting, moves) on small catalog levels). Rejected: a reachability search at restore (needless
  work for a closed form); Phase Prism's integer-only tick (a fresh Polar play has no tick). Impact: FR-002;
  counterexamples 2 and 4; Edge Cases (twist, moves, parity, tick).
- Q: What does the restored game show for the selection, a pending sweep, the camera, the hint ladder, the shimmer
  and the celebration, and how are the two persistence stills drawn? → A: No selection, no pending step, the authored
  first view of R03-G09-07 (the `PolarWaveglassInteraction` camera at the current aspect), hint ladder level 0 with
  the saved aided flag, no celebration (factor 1), and the shimmer at the caller's frame time (presentation, kept out
  of every digest by R03-G09-06). The stills are drawn by the R03-G09-05 lit drawing at 390 × 844 from that first
  view, clues off, Reduce Motion and Reduce Flashing off, the highest quality tier, frame time 0, once from the state
  before saving and once from the restored (or watched) state; the PNGs must be byte-equal within a runtime and within
  2/255 per channel across runtimes, and are written with `SHA256SUMS` to
  `docs/apps/polar-waveglass/stills-persistence/`. Rejected: saving the camera, selection, celebration or shimmer
  phase (presentation in the save); comparing digests only (it would not prove the renderer draws the restored
  truth). Impact: FR-001, FR-004; SC-R03G0908-008.
- Q: Which step lists build the out-of-moves and failed-check states of US1, a stray crest included? → A: Named,
  reproducible lists from catalog witnesses and catalog contrast moves: out of moves is pw-001 with lens 0 twist −1 six
  times (twist 2 → 20; 6 of 6 moves, open); a missed gate is pw-001 with lens 0 twist −1 once, then a commit
  (`failedCommit gateMissed:0`, pw-001's catalog contrast setting); a crest outside its window is pw-002's witness,
  one more lens 0 amplitude +1, then a commit (`crestOutsideWindow:0,144`); a crossed shard is pw-022's witness, one
  more lens 0 amplitude +1, then a commit (`shardCrossed:0,16,22`); a stray crest is the first `strayCrest` of
  R03-G09-07's fixed scan (`PolarWaveglassFeedbackTests.firstStray`: the levels in curriculum order, from each
  catalog target the single puzzle steps in control order), played as that level's witness, that one step, then a
  commit; solved is pw-021's witness, then a commit. The host test asserts each outcome's kind before saving and
  prints the stray case's level and judgement. Rejected: hand-written settings (they could show a state no play
  reaches). Impact: US1; SC-R03G0908-001.
- Q: Which experience snapshot schema does the game write, and where is its schema 1 example registered? → A: Schema 2
  through `PuzzleSave` (the progress-only schema 1 migrates by the shared 1 → 2 step); the registered schema 1 example
  that the app's migration check restores belongs to the integration packaging gate R03-G09-10, as Phase Prism's did
  at R03-G08-10, and is not built here. Rejected: registering it now (the app registry does not link the experience
  before X-R03-G09). Impact: FR-003; Exit gates.
- Q: Does the shared 65,536-byte save limit hold Polar Waveglass, or does it need a per-game value? → A: It holds;
  Polar Waveglass declares no `maxSaveBytes`. The largest honest save keeps 100 solutions spending every budget (745
  steps and 100 commits, each step written with its level's longest control name, at most
  `{"step":{"control":"lens3.amplitude","direction":-1,"tick":14}}`), 52,775 bytes of kept solutions by a count over
  the catalog, plus the progress of 100 solved levels and one play; the host test measures the exact bytes and
  asserts ≤ 65,536, and a result above it stops the feature for a plan decision instead of a silent raise. Rejected:
  declaring 131,072 like Bessel Fountain (no need; a larger limit only widens what a damaged file may hold). Impact:
  FR-011; SC-R03G0908-006; Edge Cases (size).

## Product meaning

A player who paid once can leave Polar Waveglass at any moment (a call, a swipe home, the system ending the app) and
come back to the same glass disk, every lens at the same petal count, amplitude and twist, the same moves left and the
same unlocked levels, without a network, an account or a prompt. Their best solutions are kept and can be watched
blooming into the iris again. Nothing about them leaves the device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same disk (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, every
lens's petal count, amplitude and twist, the moves spent, the outcome and the unlocked levels are exactly as they were.

**Why this priority**: losing a half-tuned rim or a solved band is the worst thing a puzzle can do to its player.

**Independent Test**: save the game in 14 states, each built from catalog witnesses, contrast moves and named wrong
steps, restore each into a fresh game, and compare the state digests. The states are:

- fresh (pw-001, no action yet);
- mid-level (pw-081 after the first 3 steps of its witness, twist +1 three times);
- a petal step (pw-021 after its first witness step, lens 0 petals −1);
- an amplitude step (pw-002 after its first witness step, lens 0 amplitude +1);
- the largest disk (pw-090 after the first 4 steps of its witness: 4 lenses, 6 gates, 6 shards);
- out of moves (pw-001 with lens 0 twist −1 six times: 6 of 6 moves, open, not solving);
- a failed check on a missed gate (pw-001 with lens 0 twist −1 once, then a commit: `failedCommit gateMissed:0`, its
  catalog contrast);
- a failed check on a crest outside its window (pw-002's witness, one more lens 0 amplitude +1, then a commit:
  `failedCommit crestOutsideWindow:0,144`, its catalog contrast);
- a failed check on a crossed shard (pw-022's witness, one more lens 0 amplitude +1, then a commit:
  `failedCommit shardCrossed:0,16,22`, its catalog contrast);
- a failed check on a stray crest (the first stray crest of R03-G09-07's fixed scan: that level's witness, its one
  catalog step, then a commit: `failedCommit strayCrest …`);
- solved (pw-021's witness, then a commit);
- all 100 solved;
- aided by hint level 3;
- with tutorial and clue settings changed.

**Acceptance Scenarios**:

1. **Given** level 81 after the first 3 steps of its witness (3 moves spent), **When** the game is saved and restored,
   **Then** the level, every petal count, amplitude and twist, the 3 moves, the outcome, the progress and the settings
   are equal and the digest is the same.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest (restore is pure).
3. **Given** a restored game, **When** the player undoes, **Then** nothing is undone: the undo history starts empty
   after a restore (shown to the player only through the disabled Undo), and the state is unchanged.
4. **Given** a fresh game saved before any action and restored, **When** the first action carries tick 0, **Then** it
   is accepted, as it would have been before saving.
5. **Given** the game is reset, **Then** it equals a fresh game with the same seed and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose progress was written in the earlier form (the R03-G09-07 progress value alone, schema 1) opens the game
after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G09-07 migrate to the current save form and keep their solved,
unaided, card and tutorial facts exactly.

**Acceptance Scenarios**:

1. **Given** a schema 1 save, **When** it is opened, **Then** it becomes a current save with the same progress, the
   last opened level (or pw-001) at its start setting, default settings and no kept solutions.
2. **Given** a save of a newer schema than the game knows, **Then** it is not opened; the shell shows its recoverable
   message with Reset, and nothing is overwritten until the player chooses Reset.
3. **Given** a damaged save (not JSON, wrong fields, a level id outside the catalog, a list length other than the lens
   count, a petal count or amplitude outside its allowed list, a twist outside 0 … 23, a turned fixed twist, more moves
   than the budget, fewer moves than the steps from the start, an excess of the wrong parity, a last tick that cannot
   hold the moves, an outcome the setting does not give), **Then** it is refused with a typed reason and the game
   offers Reset; it never crashes and never opens a half-read state.

---

### User Story 3 - Best solutions are kept and can be watched (Priority: P2)

When the player blooms a disk into its iris with fewer moves than before, that solution is kept; they can watch any
kept solution again, one step at a time, and see the crests settle into the gates.

**Why this priority**: a kept, checkable best result is the reason to return to a solved level.

**Independent Test**: solve levels with the catalog witnesses and with longer paths; the kept solution is the one with
fewer moves, it replays on a fresh level to a solve, and watching it changes neither the progress nor the current play.

**Acceptance Scenarios**:

1. **Given** level 21 solved in 5 moves and later in 3, **Then** the 3-move solution is kept; a later 4-move solve keeps
   it, and a tie keeps the older one.
2. **Given** a kept solution, **When** the player starts watching it, **Then** each Step applies its next action to a
   fresh copy of the level, the position reads "Step p of n", and the last step ends solved.
3. **Given** watching, **When** the player stops, **Then** the game returns to the play they left, unchanged.
4. **Given** a restored save whose kept solution no longer solves its level, **Then** that solution is dropped, the
   level stays solved, and the count of dropped solutions is kept for diagnostics.

---

### User Story 4 - Complete the game offline (Priority: P1)

A player with the entitlement and no network at all plays from level 1 to level 100.

**Why this priority**: a paid game that needs a network to finish is not complete.

**Independent Test**: drive all 100 levels through the game with the stored witnesses and no network; every level
solves, the progress reaches "all solved", and no network, store, account or tracking interface is referenced by the
game's sources.

**Acceptance Scenarios**:

1. **Given** no network, **When** the game prepares, **Then** every level, its solver and its witness are available
   from the game's own bundled data.
2. **Given** all 100 witnesses played in order (each witness move a step of that dial in that direction, then a
   commit), **Then** every level solves within its budget and the level list reports all solved.
3. **Given** the game's sources, **Then** none of them references a network, store, payment, advertising, analytics,
   identifier or account interface (an audit test fails otherwise).

---

### User Story 5 - Nothing about the player leaves the device (Priority: P1)

The save holds only game facts; no identifier, time, location or device data, and it is never sent anywhere.

**Why this priority**: privacy is a promise of the whole app; one game must not break it.

**Independent Test**: inspect the save of every state of US1: only the fields of the save form appear, the largest
save stays within the size limit, and no value is a time, an identifier or free text from the device.

**Acceptance Scenarios**:

1. **Given** any save, **Then** its fields are exactly the save form's fields (no extra keys) and its size is at most
   65,536 bytes.
2. **Given** the save, **Then** it contains no clock value, device or user identifier, locale, name or location.

### Edge Cases

- A save whose level is solved: restored solved; every play action is refused `levelEnded` (undo and restart too, the
  play's rule); opening a level or watching stays allowed.
- A save that is out of moves (open, moves = budget): restored open; a step is refused `budgetExhausted`, a commit is
  judged, restart is accepted, undo is empty.
- A save of a failed check (`failedCommit gateMissed …`, `crestOutsideWindow …`, `strayCrest …` or
  `shardCrossed …`): restored with the same outcome, still open; the next accepted step returns it to `open`, a repeated
  commit gives the same judgement.
- A save whose level is locked by the progress (a hand-edited save): refused as a locked level.
- A kept solution longer than 64 actions, or with an action the level refuses: dropped on restore, counted.
- Settings outside their values (a clue choice that is not system, on or off): refused as bad settings.
- A save exactly at 65,536 bytes is accepted; one byte more is refused as too large before any parsing.
- The player watches a solution and the app is suspended: the save records the play they left, not the watching.
- The player is sweeping a dial (a live preview of the step it would make) when the app is suspended: the preview is
  presentation; the save holds the setting before the sweep, and the restored game shows no preview.
- A save with `lastTick` null and 0 moves, `open`: valid (no action yet); the first action may carry tick 0. `null`
  with moves above 0 or another outcome: an invalid play.
- The first action after a restore carries a tick not above the stored last tick: refused as a stale tick (the play's
  rule); the shell's step counter continues from the stored tick, so a normal action is never refused.
- A schema 1 save whose progress fails its own decode (for example a duplicate level): migration fails; the shell shows
  its recoverable message with Reset; the store's quarantine keeps the old file.
- Hint level 3 shown, the app ended and the game restored: the play is still aided, so its solve is not unaided.
- A saved `impossible` outcome: refused as an outcome mismatch on every catalog level (none is certified impossible).
- A setting at its target with moves equal to the witness's step count is valid; one move fewer is an invalid play.
- A twist of exactly 23 is valid; 24 or −1 is an invalid play (the saved value is not taken modulo 24).
- pw-001 (one adjustable dial, the twist on the ring of 24) at twist 0 with 3 moves: the excess over the dial distance
  2 is odd and the ring is even, so no play holds it: an invalid play; the same twist with 2 or 4 moves is valid.
- pw-021 (a petal list of 3, an odd ring) at its start with 3 moves: valid (the petal dial goes once round); with 1
  move: an invalid play (no single step returns to the start).
- A failed check stored with last tick equal to its moves − 1 (no tick left for the commit): an invalid play.
- `hint.next` on an ended play or with the ladder at level 3: accepted; the ladder stays capped at 3 and the aided flag,
  once set, stays set until another level is opened (a restart keeps it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0908-001**: The game MUST provide a saved state (schema 2) holding: the open level id, the current play
  (every lens's petal count, amplitude and twist, moves, last tick or none, outcome, aided flag), the progress value of
  R03-G09-07, the kept solution per solved level, and the settings (tutorial, clues); not the undo history, the
  watching position, a sweep preview, the camera, the shimmer phase, the celebration or the selection. It MUST be
  written as one JSON object with sorted keys and no time, identifier or device field.
- **FR-R03G0908-002**: Restoring MUST rebuild the play at the stored state and re-check it against the catalog level:
  one petal count, amplitude and twist per lens, each petal count and amplitude in its allowed list, each twist in
  0 … 23 and a fixed twist at its start, 0 ≤ moves ≤ budget, moves ≥ the fewest steps from the start setting with the
  parity rule of the clarifications (Valid moves), the last tick rule (Valid last tick), the stored outcome valid for
  that setting (the outcome a commit there would give, or `open`), and the level open under the progress. Any failure
  refuses the restore with a typed reason; nothing is half-restored.
- **FR-R03G0908-003**: Migration MUST bring a schema 1 save (the R03-G09-07 progress value alone) to schema 2 without
  losing a solved, unaided, card or tutorial fact; a save newer than schema 2 MUST be refused as newer (shared store
  behaviour).
- **FR-R03G0908-004**: The state digest MUST cover the level id, the play fingerprint, the play's aided flag, the
  progress digest and the kept solutions; it MUST NOT cover the settings, the hint level shown, the watching position,
  the undo history, the dropped count, the camera, the selection, a sweep preview, the shimmer phase, the celebration
  or the quality tier. Save then restore MUST give the same digest.
- **FR-R03G0908-005**: A solve in normal play MUST keep the winning effective actions of that play (the accepted steps
  not undone, in order, then the solving commit) when it spends fewer moves than the kept solution (a tie keeps the old
  one). Watching records nothing.
- **FR-R03G0908-006**: On restore, each kept solution MUST be checked by replaying it on a fresh play of its level (at
  most 64 actions, every action accepted, ending solved); a failing one is dropped and counted, and the level stays
  solved.
- **FR-R03G0908-007**: Watching MUST be a separate mode: start (a level with a kept solution), step (one action), stop
  (back to the play left, unchanged). Watching MUST NOT change the progress, the kept solutions or the play.
- **FR-R03G0908-008**: Every invalid request MUST be refused with a stable reason code and leave the digest unchanged:
  `r03-g09.locked` (opening a locked level), `r03-g09.no-solution` (watching without one), `r03-g09.watch-end` (a step
  past the end), `r03-g09.watching` (a play action while watching), `r03-g09.not-whole` (a value that is not a whole
  number), plus the play's own rule refusals as `r03-g09.<reason>` (for example `r03-g09.staleTick`,
  `r03-g09.fixedDial`, `r03-g09.budgetExhausted`, `r03-g09.levelEnded`). A save refusal carries `r03-g09.save.<case>`
  from the shared taxonomy. A solve records the level unaided only when the play is unaided.
- **FR-R03G0908-009**: All 100 levels, the solver and the witnesses MUST come from the game's bundled data; preparing,
  playing, saving, restoring and completing the game MUST need no network, store, account or permission.
- **FR-R03G0908-010**: The game's sources MUST NOT reference network, store, payment, advertising, analytics, tracking
  identifier or account interfaces; the shared automated audit MUST scan them and fail when one appears.
- **FR-R03G0908-011**: The saved state MUST be at most 65,536 bytes (the shared default limit; Polar Waveglass
  declares no other); a larger input MUST be refused before parsing. The largest honest save (100 levels solved with
  kept solutions of their full budget) MUST fit, measured exactly by a test.
- **FR-R03G0908-012**: Reset MUST return the game to a fresh preparation with the same seed and clear only this
  experience's save; the shell's entitlement and other experiences' saves are untouched. Any save, restore or
  experience-core rule Polar Waveglass shares with an earlier round-three game MUST be a shared VisualCore piece, with
  the eight earlier round-three games' (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color
  Alchemy Spires, Gradient Locksmith, Bessel Fountain, Phase Prism) save bytes, digests and refusal codes unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards (R03-G09-07). |
| `clues` | system / on / off | system | Draw the colour-independent clue marks (R03-G09-07). |

Actions added by this feature (proposal): `level.open [1 … 100]`, `hint.next`, `watch.start [1 … 100]`, `watch.step`,
`watch.stop`, and the settings `settings.tutorial [0 … 1]`, `settings.clues [0 … 2]`. The play actions (dial steps,
undo, redo, restart, commit) are R03-G09-01's.

### Key Entities

- **Saved state (schema 2)**: open level id, play state, progress, kept solutions, settings.
- **Kept solution** (shared rule): level id, effective actions since the last restart (at most 15 when honest in this
  catalog: a budget of at most 14 steps plus the commit; more than 64 dropped), moves spent.
- **Restore refusal** (shared taxonomy): typed reason (damaged, too large, newer schema, unknown level, locked level,
  invalid play, outcome mismatch, bad settings, and bad solution in strict decode only) with a stable code.
- **Watching position** (shared): the solution's action count and the actions applied, read as "Step p of n".
- **Privacy audit** (shared, test support): the list of forbidden interfaces and the sources it scans.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0908-001**: 14 of 14 saved states of US1 restore to the same digest, on the host and on both simulator
  runtimes, and the digests of the 14 saves are equal across the three.
- **SC-R03G0908-002**: 6 of 6 schema 1 progress fixtures of R03-G09-07 migrate with every solved, unaided, card and
  tutorial fact kept.
- **SC-R03G0908-003**: Each of at least 14 malformed saves (one per refusal reason and per check of FR-002, the parity
  and last-tick rules included, plus the size limit) is refused with its typed reason; none crashes.
- **SC-R03G0908-004**: Playing the 100 stored witnesses through the game solves 100 of 100 levels, keeps 100 solutions,
  and every kept solution replays to a solve.
- **SC-R03G0908-005**: The shared privacy audit scans every source of the game and finds 0 forbidden references;
  seeding one forbidden reference in a test copy makes it fail; the eight earlier round-three games' audits still find
  0.
- **SC-R03G0908-006**: The largest honest save (all 100 solved with full-budget solutions) is at most 65,536 bytes
  (measured exactly by the test), and save plus restore of it takes under 1 second on the host (measured; not asserted
  on CI).
- **SC-R03G0908-007**: Watching a kept solution for each of 3 levels (pw-001, pw-041 with petal and amplitude steps,
  and pw-090, four lenses with 6 gates and 6 shards) shows "Step p of n" for every step, ends solved, and leaves the
  game's digest equal to its value before watching.
- **SC-R03G0908-008**: GL stills captured from the real renderer equal their references byte for byte on each runtime:
  a restored mid-level state of pw-081 (after the first 3 steps of its witness) equals the same state before saving,
  and the last step of watching pw-041's kept solution equals the solved witness state of pw-041; the stills of the
  two runtimes differ by at most 2/255 per channel.

## Non-functional guardrails

- Deterministic: no clock, random source, network or device state in the game; the caller passes accessibility flags
  and the frame time.
- Bounded: restore work is at most 100 replays of at most 64 actions plus one judgement per level (at most 4 lenses,
  24 spokes, 6 gates and 8 shards); the save is ≤ 64 KiB.
- Code-only visuals: stills come from the GL renderer of R03-G09-05 and R03-G09-07, never mockups.
- Shared changes (VisualCore, VisualCoreTestSupport), if the copy check finds any, carry `///` docs, an API baseline
  update, tests and the reference regression in two chunks; the eight earlier round-three games' tests and pinned
  digests are the proof that they changed no byte of those games.

## Replay, invalid actions, UI and limits

- **Replay strategy:** kept solutions are effective-action traces replayed on a fresh play of the catalog level; the
  current play is restored by state with re-checked invariants (its undo history is not kept).
- **Invalid action:** refused with its code; the state and digest are unchanged; the UI announces the refusal text.
- **UI:** a Watch control on a solved level with a kept solution; Step and Stop while watching; "Step p of n" as the
  watching value; Undo disabled after a restore until a new action. The shell owns Reset and the recoverable message.
- **Limits:** 100 levels; 1 … 4 lenses, 1 … 6 gates and 0 … 8 shards per level; budgets 5 … 14 moves; kept solution
  ≤ 64 actions; save ≤ 64 KiB; watching one level at a time.

## Counterexamples (real cases the feature must catch)

1. A save claiming pw-002 is solved at its start setting (amplitude 1; its witness needs two amplitude steps to 3):
   refused as an outcome mismatch.
2. A save of pw-041 with lens 1's fixed twist at 5 instead of its start 0, or with lens 0's petal count at 2 (not in
   its allowed list [1]): refused as an invalid play.
3. A kept solution for pw-001 that is the witness of pw-002: its first action, a step of `lens0.amplitude`, is refused
   `fixedDial` on pw-001 (one allowed amplitude), so it is dropped on restore, the level stays solved, and the dropped
   count is 1.
4. A save of pw-081 at its solving target with 1 move spent (its witness needs 9 steps): refused as an invalid play.

## Impossible states

- A solved outcome with moves above the budget; a play on a locked level; a kept solution for an unsolved level;
  watching a level without a kept solution; a save with a schema above 2 opened; a turned fixed twist; a petal count
  or amplitude outside its allowed list; a twist outside 0 … 23; a setting nearer in moves than in steps; an excess of
  a parity no ring allows; moves or an ended outcome with no tick; a `failedCommit` naming a gate, crest or shard the
  judgement does not give.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the shared state store, the migration chain, the digest
builder, the R03-G09-07 progress value, the catalog cache or any shared puzzle save, session or persistence piece
instead of using them, or if it copies Phase Prism's or Bessel Fountain's save envelope, size check, restore checks or
experience-core routing where a shared piece can carry them.

## Exit gates

Each gate is proven by a run-check attestation with exit 0 (never by a checkbox):

- Host tests of any new or changed shared piece and of Polar's save, migration, restore, reconciliation, watching,
  completion and privacy audit (`swift test`).
- The eight earlier round-three games unchanged after any shared change or adoption: their host suites with their
  pinned digests, and the package manifest check of each adopting game.
- Simulator tests on iOS 27.2 and 26.5 of the Polar suites and the stills; stills compared across runtimes.
- API baseline and documentation checks; ci-local, the VisualCore host suite, the reference regression in two chunks
  if VisualCore changes, script tests, docs; the catalog check last before record.
- Device items (after ImplementationLock-100): real termination and relaunch, airplane-mode completion, on D1–D3.

## Proposed files (not yet built)

- Shared (VisualCore, the plan's copy check, L1): `VisualCoreMath/RingTurns.swift` (edit: `RingTurns.holds(moves:
  sizes:distances:)`, the walk-parity rule over independent rings), its tests
  `Tests/VisualCoreMathTests/RingTurnsHoldsTests.swift`, and its adoption by Phase Prism's private restore helper in
  `PhasePrism/Core/PhasePrismPlay.swift` with every verdict, byte, digest and test unchanged.
- `PolarWaveglass/Core/PolarWaveglassSolutions.swift`: Polar's kept solution and trace over the shared rules.
- `PolarWaveglass/Core/PolarWaveglassPlay.swift` (edit): a play restored at a checked state, with its closed-form
  restore check.
- `PolarWaveglass/Scene/PolarWaveglassSave.swift`: the codes, the catalog cache over `BundledCatalogCache`, the game
  type, the saved state, its canonical JSON, validation and the 1 → 2 step over `PuzzleSave`.
- `PolarWaveglass/Scene/PolarWaveglassExperienceCore.swift`: the experience core (actions, digest, snapshot, restore,
  watching, outcome) over the shared puzzle experience core.
- Tests: `CoreTests/PolarWaveglassSolutionsTests.swift`, `CoreTests/PolarWaveglassPlayRestoreTests.swift`,
  `CoreTests/PolarWaveglassPrivacyAuditTests.swift`, `SceneTests/PolarWaveglassSaveTests.swift`,
  `SceneTests/PolarWaveglassExperienceCoreTests.swift`, `ExperienceTests/PolarWaveglassPersistenceStillTests.swift`;
  fixtures `SceneTests/Fixtures/save-fixtures.json`; stills `docs/apps/polar-waveglass/stills-persistence/`.

## Assumptions

- The R03-G09-07 progress value (schema 1) is the earlier save form: before this feature the game had no other stored
  state, so the only migration step is 1 → 2.
- The shell saves at suspension and at safe points and owns Reset and the recoverable message (shared contract E-05).
- Entitlement is enforced by the shell before the experience opens (E-15); this feature adds nothing to it.
- A witness is played as its moves in order (a step of `lens<i>.petals`, `lens<i>.amplitude` or `lens<i>.twist` by
  the direction), then a commit; the catalog's budgets hold every witness with 2 … 4 moves to spare.
- Lifting a game's piece is acceptable only where that game's bytes, digests and codes stay the same.
