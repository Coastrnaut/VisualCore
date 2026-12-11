# Feature Specification: R03-G08-08 — Phase Prism: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g08-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-11

**Status**: Draft

**Ledger gate**: R03-G08-08 (migration ledger, game feature of experience R03-G08) · FR-R03G0808-###,
SC-R03G0808-###, T-R03G0808-###

**Input**: the archived R03-G08-08 `/speckit-specify` prompt with the canonical overrides of the invocation. Product
intent: "Route coherent light packets through wave-splitting chambers." Feature contract: "Version profiles, local
save and migration; no ads, IAP, subscriptions, image-model dependency or mandatory network." Math basis:
u(t) = Σ A_i sin(ω_i t + φ_i) with quantized frequency ratios and phases (here each chamber's quarter-turn dial and
each packet's harmonic from its allowed list); solver basis: bounded integer enumeration of every setting with an
exact judgement of beads and traps in Gaussian integers.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G08 inside the single VisualCore app: sources go to the existing Phase
  Prism targets of `Packages/ExperiencesRound03`; no app target, bundle identifier, scheme or store listing. The app
  links the experience and registers it in the catalog only at its integration gate X-R03-G08.
- **Money.** The source's "no IAP" is replaced by the app's one rule: Phase Prism is a premium experience, unlocked by
  the shared USD 1.99 non-consumable through the shared purchase controller (tier `premium`). The game itself never
  asks the store, never shows a price and never takes a payment; the app shell refuses to open it without the
  entitlement. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Shared pieces, reused unchanged:** the experience core contract and its conformance checks, the shared state store
  (one save per experience, atomic replace, quarantine of an unreadable save, "newer schema" refusal), the migration
  chain, the digest builder, the shared level progress (here `PrismProgress` of R03-G08-07), the load-once catalog
  cache `BundledCatalogCache`, and the puzzle save and session family of R03-G02-08 … R03-G07-08: `TraceableAction`,
  `ActionTrace`, `KeptSolution`, `KeptSolutions` with the 64-action bound and its replay check and reconciliation,
  `SolutionWatch` ("Step p of n"), `StrictJSON`, `PuzzleCodePrefix`, `PuzzleSaveRefusal`, `PuzzleRuleCode`,
  `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSave<Game>` over `PuzzleGame` (with its per-game `maxSaveBytes`,
  default 65,536), `PuzzleSession<Game>` over `PuzzleSessionGame`, `PuzzleWatching`, the shared puzzle experience core
  and restore verdict, `GuideSettings.jsonObject` and `SourcePrivacyAudit` in test support.
- **Shared pieces, lifted (owner ruling of 2026-12-03, maximal reuse).** Any part of the save, restore or experience
  core that Phase Prism would otherwise copy from Bessel Fountain's R03-G07-08 files (`BesselFountainSolutions.swift`,
  `BesselFountainSave.swift`, `BesselFountainExperienceCore.swift`) becomes a shared VisualCore piece (proposal; the
  exact split is a plan decision, made by the round-three copy check). The plan's copy check (research D1) found one:
  the identical mapping of a play's result to the move result in six games' `perform`, lifted as L1, a shared
  `PuzzleMoveResult` initializer. The earlier games adopt it with their save bytes, digests, refusal codes and every
  test unchanged; where a shared form would change one of their bytes, that part stays in the game.
- **Device-only items:** a real app termination and relaunch on D1–D3, and the airplane-mode completion check, after
  ImplementationLock-100. **Owner-only items:** none (no store, signing or account step is needed for this feature).
- **Prior completions (traceability, the last two):**
  - R03-G08-06 (pass 2026-12-11): touch and spatial interaction — sweeping a chamber's or source's dial a quarter
    turn or one harmonic with a live preview, tap and depth picking of chambers, sources, rings and cages, the bounded
    orbit camera, the highlight variants, the 16-key keyboard map and the VoiceOver elements; 38 pointer transcripts
    with their pinned interaction digest.
  - R03-G08-07 (pass 2026-12-11): the four-step tutorial and eight idea cards, `PrismProgress` (the shared level
    progress with Prism's rules: ids "pp-001" … "pp-100", 5 bands of 20, schema 1, canonical JSON, six pinned SHA-256
    digests), the level list, status sentences, the hint ladder over the solver witness, the colour-independent clues
    (the shared `SurfaceClueMark`), the ring shortfall hints and the comfort mapping.

## Clarifications

Facts checked read-only in the committed code on 2026-12-11 (they are the ground the requirements below stand on):

- `PhasePrismPlay` has `init(level:)` and `mutating func apply(_:) -> Result<PrismPlayState, PrismRejection>` only. It
  has no restoring initializer, and its undo and redo history (`SnapshotHistory`) is private.
- A phase step of an adjustable chamber turns its dial a quarter turn (mod 4); a harmonic step of an adjustable packet
  (more than one allowed harmonic) moves to the next or previous harmonic of its allowed list, wrapping. Each step
  costs one move; undo, redo, restart and commit are free. Undo and redo restore an earlier (setting, moves) snapshot;
  restart returns to the start setting with 0 moves.
- A commit judges the setting with `PhasePrismCrystal.judge`: `solved` ends the play solved, `impossible` (a certified
  impossible level) ends it impossible, a `beadDim` or `trapLit` judgement leaves it open as `failedCommit
  <judgement>`. There is no "out of moves" outcome: a play with every move spent stays open (R03-G08-07 reports it as
  out of moves); a commit there is still judged.
- An ended play (solved or impossible) refuses every action as `levelEnded`, undo and restart included. Then an action
  whose tick is not above the last accepted tick is refused `staleTick`; a chamber or packet index outside the level is
  `unknownControl`; a direction other than ±1 is `badDirection`; a fixed chamber is `fixedChamber`; a packet with one
  allowed harmonic is `harmonicLocked`; a step with every move spent is `budgetExhausted`; undo and redo with nothing
  to restore are `nothingToUndo` and `nothingToRedo`.
- `PrismPlayState` holds the level fingerprint, the setting (`PrismSetting`: `phases`, one per chamber, and
  `harmonics`, one per packet, `Codable`), the moves, the last tick and the outcome. It is `Hashable` but not
  `Codable`. Its fingerprint covers the level fingerprint, the phases, the harmonics, the moves and the outcome's
  canonical text (`open`, `failedCommit <judgement>`, `solved`, `impossible`) and leaves out the last tick.
- `PhasePrismAction` is `Codable` (synthesized, for example `{"phase":{"chamber":0,"direction":1,"tick":1}}`,
  `{"harmonic":{"direction":-1,"packet":0,"tick":2}}`, `{"commit":{"tick":3}}`).
- `PhasePrismCrystal.dialSteps(_:from:to:)` gives the fewest dial turns between two settings of a level (R03-G08-02).
- The catalog has 100 levels "pp-001" … "pp-100": 2 … 6 lanes, 2 … 8 layers, 1 … 9 chambers (409 in all, 160 fixed),
  1 … 3 packets (155 in all, 49 adjustable, allowed lists of 1 … 4 harmonics), 0 … 6 traps (80 levels have traps),
  budgets 5 … 12 (681 in all), witnesses of 1 … 10 turns (361 phase and 40 harmonic turns) with 2 … 4 moves to spare,
  and no certified-impossible level.
- The R03-G08-07 progress is `PrismProgress` (the shared `LevelProgress` with prefix "pp-", 100 levels, 20 per band).
  It has schema 1, canonical JSON, a `last` opened level and typed decode errors. The hint ladder is
  `PrismGuideFeedback.hint(level:play:ladderLevel:)` over the shared `HintLadder`.
- Bessel Fountain's save is `PuzzleSave<BesselFountainGame>` with the shared 1 → 2 step, its catalog cache is a
  `BundledCatalogCache`, its experience core is the shared puzzle experience core over the same game type, and its
  play has a restoring initializer checked by the shared restore verdict. `PuzzleSave.maxBytes` returns
  `Game.maxSaveBytes`, 65,536 unless a game declares more (Bessel Fountain declares 131,072).

Decisions (taken autonomously under the owner's standing delegation: the safest well-supported option and Bessel
Fountain's R03-G07-08 decisions where the game does not differ):

- **Save form.** The payload is schema 2: one JSON object with sorted keys `{"kept", "level", "play", "progress",
  "settings"}`, built with the shared `PuzzleSave` envelope:
  - `level`: the open level id ("pp-001" … "pp-100").
  - `play`: `{"aided", "harmonics", "lastTick", "moves", "outcome", "phases"}`, with the outcome in its canonical
    text.
  - `progress`: the R03-G08-07 progress object.
  - `kept`: an array sorted by level id of `{"actions", "level", "moves"}`.
  - `settings`: `{"clues": "system"|"on"|"off", "tutorial": true|false}`.

  The digest domain is `"r03-g08.phase-prism.v2"`. It covers, in order: the level id, the play fingerprint, the aided
  flag, the progress digest and the kept solutions. Rejected: storing the scene, camera, sweep preview, shimmer phase
  or selection (presentation, not truth); a `Codable` dump of the state (not canonical, and it would carry the undo and
  redo history). Impact: FR-001, FR-004.
- **Stored outcome.** Valid only when it is the outcome a commit at that setting would give, or `open`: `open` for any
  valid setting; `failedCommit <judgement>` only when the judgement at that setting is exactly that `beadDim` or
  `trapLit` judgement; `solved` only when the judgement is `solved`; `impossible` only when the judgement is
  `impossible`. Anything else is an outcome mismatch. Rejected: trusting the stored outcome (a hand-edited save could
  claim a solve). Impact: FR-002; counterexample 1.
- **Valid setting.** One phase per chamber, each 0 … 3, every fixed chamber at its start phase; one harmonic per packet,
  each in its packet's allowed list (so a one-harmonic packet keeps its only harmonic). Every such setting is reachable
  (phases wrap mod 4, harmonics wrap over their list). Anything else is an invalid play. Rejected: accepting a setting
  the rules cannot reach. Impact: FR-002; counterexample 2.
- **Valid moves.** 0 ≤ moves ≤ budget, moves ≥ d = `dialSteps(start, setting)` (every snapshot a play holds was
  reached by exactly its moves of steps from the start, so it is never nearer in moves than in turns), the parity rule
  (moves − d even, unless an adjustable packet with 3 allowed harmonics can absorb an odd excess: its own distance 1,
  or distance 0 with an excess of at least 3; with no adjustable variable, moves = 0), and lastTick ≥ moves (every
  move is an accepted action with a strictly rising tick). A non-open outcome needs lastTick ≥ moves + 1 (the commit
  came after the moves). The parity rule and the commit bound were found by the plan (research D3).
  Rejected: Bessel Fountain's weaker "moves within the budget" alone (a save at the target with 1 move spent on a
  six-turn level would claim a play no player made). Impact: FR-002; counterexample 4.
- **Migration 1 → 2.** A schema 1 save (the progress alone) opens the progress's `last` level, or "pp-001" when it is
  null, at its start setting with 0 moves, tick 0, `open`, not aided, the standard settings and no kept solutions (the
  shared step). Impact: FR-003; US2/AC1.
- **Kept solution.** The effective actions of the winning play since its last restart: the accepted steps not undone,
  in order, then the solving commit, each in the play's synthesized JSON with sorted keys and ticks renumbered 1 … n,
  kept and screened by the shared `KeptSolutions`. Honest traces hold at most 12 steps + 1 commit = 13 actions in this
  catalog; a trace above the shared bound of 64 is dropped on restore. `moves` is the winning state's moves.
  Impact: FR-005, FR-006, FR-011.
- **Save size limit.** The shared default of 65,536 bytes holds Phase Prism: the largest honest save (all 100 levels
  solved, each kept solution spending the full budget: 681 steps and 100 commits) is about 39 KB of kept solutions
  plus the progress and one play (estimate, measured exactly by a test). Phase Prism declares no `maxSaveBytes`.
  Rejected: a larger per-game limit (not needed; a larger limit only widens what a damaged file may hold). Impact:
  FR-011; SC-006.
- **Aided flag.** The experience core owns the R03-G08-07 hint ladder: `hint.next` advances it (refused
  `r03-g08.watching` while watching); any accepted step, undo, redo or restart resets its level to 0; the play's aided
  flag is saved as `play.aided` and restored; opening a level starts a new, unaided play; a solve records the level
  unaided only when the play is unaided. The aided flag is in the digest, the ladder level shown is not. Impact:
  FR-001, FR-004, FR-008.
- **Session routing.** Exactly the shared puzzle session's with the prefix `r03-g08`: `level.open n` refused
  `r03-g08.watching` while watching and `r03-g08.locked` when level n is not open, else a fresh unaided play of level n
  (the open level included); `watch.start n` needs a kept solution (else `r03-g08.no-solution`) of any solved level;
  `watch.stop` returns to the play left; a value that is not a whole number is refused `r03-g08.not-whole` first.
  Impact: FR-007, FR-008, FR-012.
- **Proof states.** Every saved state is built from catalog witnesses and named wrong steps, never by writing a setting
  by hand. The restored still is pp-081 after the first 3 turns of its witness; the watching still is the last step of
  pp-041's kept witness solution, compared with the solved witness state drawn directly. Impact: US1; SC-001, SC-008.
- **Reconciling restore.** The shared `PuzzleSave` rule: the strict decode refuses a stale kept solution as
  `r03-g08.save.badSolution`; the reconciling decode, which the shell uses, drops and counts it, keeps the level solved
  and replays the survivors. Impact: FR-006; US3/AC4; counterexample 3.

### Session 2026-12-11

Answered autonomously under the owner's standing delegation (recommended option first, existing project patterns),
each checked read-only in the committed code on 2026-12-11:

- Q: In what exact form is "a setting and moves the rules can reach" checked on restore? → A: In closed form against
  the level alone: phase count = chamber count and harmonic count = packet count; every phase in 0 … 3 (the saved
  value is not taken modulo 4, so 4 and −1 are refused although `dialSteps` would reduce them); a fixed chamber at its
  start phase; every harmonic in its packet's `allowed` list; 0 ≤ moves ≤ budget; moves ≥
  `PhasePrismCrystal.dialSteps(level, from: level.startSetting, to: setting)` (non-nil by the checks before it); last
  tick ≥ moves, and ≥ 1 when the outcome is not `open` (refined by the plan, research D3: the parity rule of the moves
  and last tick ≥ moves + 1 for a non-open outcome). Every snapshot a play holds is a start followed by exactly its
  moves of ±1 steps (undo and redo restore such snapshots, restart returns to the start with 0), so these checks pass
  exactly when some play reaches the saved state. Rejected: a reachability search (needless work for a closed form);
  Bessel Fountain's weaker form without the turn distance (counterexample 4 would pass). Impact: FR-002;
  counterexamples 2 and 4; Edge Cases (phase, moves).
- Q: What does the restored game show for the selection, a pending sweep, the camera, the hint ladder and the
  shimmer, and how are the two persistence stills drawn? → A: No selection, no pending turn, the authored first view of
  R03-G08-07 (the `PhasePrismInteraction` camera at the current aspect), hint ladder level 0 with the saved aided flag,
  and the shimmer at the caller's frame time (presentation, kept out of every digest by R03-G08-06). The stills are
  drawn by the R03-G08-05 lit drawing at 390 × 844 from that first view, clues off, Reduce Motion and Reduce Flashing
  off, the highest quality tier, frame time 0, once from the state before saving and once from the restored (or
  watched) state; the PNGs must be byte-equal within a runtime and within 2/255 per channel across runtimes, and are
  written with `SHA256SUMS` to `docs/apps/phase-prism/stills-persistence/`. Rejected: saving the camera, selection or
  shimmer phase (presentation in the save); comparing digests only (it would not prove the renderer draws the
  restored truth). Impact: FR-001, FR-004; SC-R03G0808-008.
- Q: Which step lists build the out-of-moves and failed-check states of US1? → A: Named, reproducible lists: out of
  moves is pp-001 with chamber 0 turned −1 five times (phase 1 → 0 → 3 → 2 → 1 → 0; 5 of 5 moves, open, not the target
  phase 2); a failed check on a dim bead is pp-001's witness (chamber 0 +1), one more chamber 0 +1, then a commit
  (`failedCommit beadDim:0,2,0,8/16`, the catalog contrast); a failed check on a lit trap is pp-021 from its start
  with chamber 1 turned −1, then a commit (`failedCommit trapLit …`, the very play R03-G08-07's feedback tests pin with
  "Packet 1 lights the trap at layer 2, lane 1 with 16 of 16"); solved is pp-021's witness, then a commit. The host
  test asserts each outcome's kind before saving. Rejected: hand-written settings (they could show a state no play
  reaches). Impact: US1; SC-R03G0808-001.
- Q: Which experience snapshot schema does the game write, and where is its schema 1 example registered? → A: Schema 2
  through `PuzzleSave` (the progress-only schema 1 migrates by the shared 1 → 2 step); the registered schema 1 example
  that the app's migration check restores belongs to the integration packaging gate R03-G08-10, as Bessel Fountain's
  did at R03-G07-10, and is not built here. Rejected: registering it now (the app registry does not link the
  experience before X-R03-G08). Impact: FR-003; Exit gates.
- Q: Does the shared 65,536-byte save limit hold Phase Prism, or does it need a per-game value? → A: It holds; Phase
  Prism declares no `maxSaveBytes`. The largest honest save keeps 100 solutions spending every budget (681 turns and
  100 commits, each turn at most `{"phase":{"chamber":8,"direction":-1,"tick":13}}`), about 39,000 bytes of kept
  solutions by a count over the catalog, plus the progress of 100 solved levels and one play; the host test measures
  the exact bytes and asserts ≤ 65,536. Rejected: declaring 131,072 like Bessel Fountain (no need; a larger limit only
  widens what a damaged file may hold). Impact: FR-011; SC-R03G0808-006; Edge Cases (size).

## Product meaning

A player who paid once can leave Phase Prism at any moment (a call, a swipe home, the system ending the app) and come
back to the same crystal, every chamber at the same quarter turn and every packet at the same harmonic, the same moves
left and the same unlocked levels, without a network, an account or a prompt. Their best solutions are kept and can be
watched lighting the beads again. Nothing about them leaves the device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same crystal (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, every
chamber's dial and packet's harmonic, the moves spent, the outcome and the unlocked levels are exactly as they were.

**Why this priority**: losing a half-tuned crystal or a solved band is the worst thing a puzzle can do to its player.

**Independent Test**: save the game in 12 states, each built from catalog witnesses and named wrong steps, restore each
into a fresh game, and compare the state digests. The states are: fresh (pp-001); mid-level (pp-081 after the first 3
turns of its witness: a harmonic back, a chamber back, a chamber forward); a harmonic turned (pp-041 after its first
witness turn, harmonic forward); a backward chamber turn (pp-002 after both witness turns, the second −1, not
committed); the largest crystal (pp-096 after 4 witness turns: 8 chambers, 6 lanes, 8 layers); out of moves (pp-001 with
chamber 0 turned −1 five times: 5 of 5 moves, open, not solving); a failed check on a dim bead (pp-001's witness, one
more chamber 0 +1, then a commit: `failedCommit beadDim:0,2,0,8/16`, the catalog contrast); a failed check on a lit trap
(pp-021 from its start with chamber 1 turned −1, then a commit: `failedCommit trapLit …`); solved (pp-021's witness,
then a commit); all 100 solved; aided by hint level 3; and with tutorial and clue settings changed.

**Acceptance Scenarios**:

1. **Given** level 81 after the first 3 turns of its witness (3 moves spent), **When** the game is saved and restored,
   **Then** the level, every phase and harmonic, the 3 moves, the outcome, the progress and the settings are equal and
   the digest is the same.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest (restore is pure).
3. **Given** a restored game, **When** the player undoes, **Then** nothing is undone: the undo history starts empty
   after a restore (shown to the player only through the disabled Undo), and the state is unchanged.
4. **Given** the game is reset, **Then** it equals a fresh game with the same seed and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose progress was written in the earlier form (the R03-G08-07 progress value alone, schema 1) opens the game
after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G08-07 migrate to the current save form and keep their solved,
unaided, card and tutorial facts exactly.

**Acceptance Scenarios**:

1. **Given** a schema 1 save, **When** it is opened, **Then** it becomes a current save with the same progress, the
   last opened level (or pp-001) at its start setting, default settings and no kept solutions.
2. **Given** a save of a newer schema than the game knows, **Then** it is not opened; the shell shows its recoverable
   message with Reset, and nothing is overwritten until the player chooses Reset.
3. **Given** a damaged save (not JSON, wrong fields, a level id outside the catalog, a phase count other than the
   chamber count, a harmonic count other than the packet count, a phase outside 0 … 3, a turned fixed chamber, a
   harmonic outside its packet's list, more moves than the budget, fewer moves than the turns from the start, a last
   tick below the moves, an outcome the setting does not give), **Then** it is refused with a typed reason and the game
   offers Reset; it never crashes and never opens a half-read state.

---

### User Story 3 - Best solutions are kept and can be watched (Priority: P2)

When the player lights a crystal with fewer moves than before, that solution is kept; they can watch any kept solution
again, one turn at a time, and see the beads light up.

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
2. **Given** all 100 witnesses played in order (each witness move a phase or harmonic turn of that chamber or packet in
   that direction, then a commit), **Then** every level solves within its budget and the level list reports all
   solved.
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
- A save of a failed check (`failedCommit beadDim …` or `failedCommit trapLit …`): restored with the same outcome, still
  open; the next accepted step returns it to `open`.
- A save whose level is locked by the progress (a hand-edited save): refused as a locked level.
- A kept solution longer than 64 actions, or with an action the level refuses: dropped on restore, counted.
- Settings outside their values (a clue choice that is not system, on or off): refused as bad settings.
- A save exactly at 65,536 bytes is accepted; one byte more is refused as too large before any parsing.
- The player watches a solution and the app is suspended: the save records the play they left, not the watching.
- The player is sweeping a dial (a live preview of the turn it would make) when the app is suspended: the preview is
  presentation; the save holds the setting before the sweep, and the restored game shows no preview.
- The first action after a restore carries a tick not above the stored last tick: refused as a stale tick (the play's
  rule); the shell's step counter continues from the stored tick, so a normal action is never refused.
- A schema 1 save whose progress fails its own decode (for example a duplicate level): migration fails; the shell shows
  its recoverable message with Reset; the store's quarantine keeps the old file.
- Hint level 3 shown, the app ended and the game restored: the play is still aided, so its solve is not unaided.
- A saved `impossible` outcome: refused as an outcome mismatch on every catalog level (none is certified impossible).
- A setting at its target with moves equal to the witness's turn count is valid; one move fewer is an invalid play.
- A phase of exactly 3 is valid; 4 or −1 is an invalid play.
- pp-001 (one adjustable chamber, ring of 4) at phase 2 with 2 moves: the excess over the dial distance 1 is odd, so no
  play holds it: an invalid play; the same phase with 1 or 3 moves is valid.
- A failed check stored with last tick equal to its moves (no tick left for the commit): an invalid play.
- `hint.next` on an ended play or with the ladder at level 3: accepted; the ladder stays capped at 3 and the aided flag,
  once set, stays set until another level is opened (a restart keeps it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0808-001**: The game MUST provide a saved state (schema 2) holding: the open level id, the current play
  (every chamber's phase and packet's harmonic, moves, last tick, outcome, aided flag), the progress value of
  R03-G08-07, the kept solution per solved level, and the settings (tutorial, clues); not the undo history, the
  watching position, a sweep preview, the camera, the shimmer phase or the selection. It MUST be written as one JSON
  object with sorted keys and no time, identifier or device field.
- **FR-R03G0808-002**: Restoring MUST rebuild the play at the stored state and re-check it against the catalog level:
  one phase per chamber in 0 … 3, every fixed chamber at its start phase, one harmonic per packet in its allowed list, 0
  ≤ moves ≤ budget, moves ≥ the fewest turns from the start setting with the parity rule of the clarifications (Valid
  moves), last tick ≥ moves (and ≥ moves + 1 for a non-open outcome), the stored outcome valid for that setting (the
  outcome a commit there would give, or `open`), and the level open under the progress. Any failure refuses the restore
  with a typed reason; nothing is half-restored.
- **FR-R03G0808-003**: Migration MUST bring a schema 1 save (the R03-G08-07 progress value alone) to schema 2 without
  losing a solved, unaided, card or tutorial fact; a save newer than schema 2 MUST be refused as newer (shared store
  behaviour).
- **FR-R03G0808-004**: The state digest MUST cover the level id, the play state fingerprint, the play's aided flag, the
  progress digest and the kept solutions; it MUST NOT cover the settings, the hint level shown, the watching position,
  the undo history, the dropped count, the camera, the selection, a sweep preview, the shimmer phase or the quality
  tier. Save then restore MUST give the same digest.
- **FR-R03G0808-005**: A solve in normal play MUST keep the winning effective actions of that play (the accepted steps
  not undone, in order, then the solving commit) when it spends fewer moves than the kept solution (a tie keeps the old
  one). Watching records nothing.
- **FR-R03G0808-006**: On restore, each kept solution MUST be checked by replaying it on a fresh play of its level (at
  most 64 actions, every action accepted, ending solved); a failing one is dropped and counted, and the level stays
  solved.
- **FR-R03G0808-007**: Watching MUST be a separate mode: start (a level with a kept solution), step (one action), stop
  (back to the play left, unchanged). Watching MUST NOT change the progress, the kept solutions or the play.
- **FR-R03G0808-008**: Every invalid request MUST be refused with a stable reason code and leave the digest unchanged:
  `r03-g08.locked` (opening a locked level), `r03-g08.no-solution` (watching without one), `r03-g08.watch-end` (a step
  past the end), `r03-g08.watching` (a play action while watching), `r03-g08.not-whole` (a value that is not a whole
  number), plus the play's own rule refusals as `r03-g08.<reason>` (for example `r03-g08.staleTick`,
  `r03-g08.fixedChamber`, `r03-g08.harmonicLocked`, `r03-g08.budgetExhausted`, `r03-g08.levelEnded`). A save refusal
  carries `r03-g08.save.<case>` from the shared taxonomy. A solve records the level unaided only when the play is
  unaided.
- **FR-R03G0808-009**: All 100 levels, the solver and the witnesses MUST come from the game's bundled data; preparing,
  playing, saving, restoring and completing the game MUST need no network, store, account or permission.
- **FR-R03G0808-010**: The game's sources MUST NOT reference network, store, payment, advertising, analytics, tracking
  identifier or account interfaces; the shared automated audit MUST scan them and fail when one appears.
- **FR-R03G0808-011**: The saved state MUST be at most 65,536 bytes (the shared default limit; Phase Prism declares no
  other); a larger input MUST be refused before parsing. The largest honest save (100 levels solved with kept
  solutions of their full budget) MUST fit, measured exactly by a test.
- **FR-R03G0808-012**: Reset MUST return the game to a fresh preparation with the same seed and clear only this
  experience's save; the shell's entitlement and other experiences' saves are untouched. Any save, restore or
  experience-core rule Phase Prism shares with an earlier round-three game MUST be a shared VisualCore piece, with
  Harmonic Helix's, Ripple Clockwork's, Prism Symphony's, Harmonic Archipelago's, Color Alchemy Spires', Gradient
  Locksmith's and Bessel Fountain's save bytes, digests and refusal codes unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards (R03-G08-07). |
| `clues` | system / on / off | system | Draw the colour-independent clue marks (R03-G08-07). |

Actions added by this feature (proposal): `level.open [1 … 100]`, `hint.next`, `watch.start [1 … 100]`, `watch.step`,
`watch.stop`, and the settings `settings.tutorial [0 … 1]`, `settings.clues [0 … 2]`. The play actions (phase and
harmonic turns, undo, redo, restart, commit) are R03-G08-01's.

### Key Entities

- **Saved state (schema 2)**: open level id, play state, progress, kept solutions, settings.
- **Kept solution** (shared rule): level id, effective actions since the last restart (at most 13 when honest in this
  catalog: a budget of at most 12 turns plus the commit; more than 64 dropped), moves spent.
- **Restore refusal** (shared taxonomy): typed reason (damaged, too large, newer schema, unknown level, locked level,
  invalid play, outcome mismatch, bad settings, and bad solution in strict decode only) with a stable code.
- **Watching position** (shared): the solution's action count and the actions applied, read as "Step p of n".
- **Privacy audit** (shared, test support): the list of forbidden interfaces and the sources it scans.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0808-001**: 12 of 12 saved states of US1 restore to the same digest, on the host and on both simulator
  runtimes, and the digests of the 12 saves are equal across the three.
- **SC-R03G0808-002**: 6 of 6 schema 1 progress fixtures of R03-G08-07 migrate with every solved, unaided, card and
  tutorial fact kept.
- **SC-R03G0808-003**: Each of at least 12 malformed saves (one per refusal reason and per check of FR-002, plus the
  size limit) is refused with its typed reason; none crashes.
- **SC-R03G0808-004**: Playing the 100 stored witnesses through the game solves 100 of 100 levels, keeps 100 solutions,
  and every kept solution replays to a solve.
- **SC-R03G0808-005**: The shared privacy audit scans every source of the game and finds 0 forbidden references;
  seeding one forbidden reference in a test copy makes it fail; the seven earlier round-three games' audits still find
  0.
- **SC-R03G0808-006**: The largest honest save (all 100 solved with full-budget solutions) is at most 65,536 bytes
  (measured exactly by the test), and save plus restore of it takes under 1 second on the host (measured; not asserted
  on CI).
- **SC-R03G0808-007**: Watching a kept solution for each of 3 levels (pp-001, pp-041 with a harmonic turn and pp-096,
  eight chambers on 6 lanes and 8 layers) shows "Step p of n" for every step, ends solved, and leaves the game's
  digest equal to its value before watching.
- **SC-R03G0808-008**: GL stills captured from the real renderer equal their references byte for byte on each runtime:
  a restored mid-level state of pp-081 (after the first 3 turns of its witness) equals the same state before saving,
  and the last step of watching pp-041's kept solution equals the solved witness state of pp-041; the stills of the two
  runtimes differ by at most 2/255 per channel.

## Non-functional guardrails

- Deterministic: no clock, random source, network or device state in the game; the caller passes accessibility flags
  and the frame time.
- Bounded: restore work is at most 100 replays of at most 64 actions plus one judgement per level (at most 9 chambers,
  3 packets, 10 beads and 6 traps on 8 layers); the save is ≤ 64 KiB.
- Code-only visuals: stills come from the GL renderer of R03-G08-05 and R03-G08-07, never mockups.
- Shared changes (VisualCore, VisualCoreTestSupport), if the copy check finds any, carry `///` docs, an API baseline
  update, tests and the reference regression in two chunks; the seven earlier round-three games' tests and pinned
  digests are the proof that they changed no byte of those games.

## Replay, invalid actions, UI and limits

- **Replay strategy:** kept solutions are effective-action traces replayed on a fresh play of the catalog level; the
  current play is restored by state with re-checked invariants (its undo history is not kept).
- **Invalid action:** refused with its code; the state and digest are unchanged; the UI announces the refusal text.
- **UI:** a Watch control on a solved level with a kept solution; Step and Stop while watching; "Step p of n" as the
  watching value; Undo disabled after a restore until a new action. The shell owns Reset and the recoverable message.
- **Limits:** 100 levels; 1 … 9 chambers, 1 … 3 packets, 2 … 6 lanes, 2 … 8 layers and 0 … 6 traps per level; budgets
  5 … 12 moves; kept solution ≤ 64 actions; save ≤ 64 KiB; watching one level at a time.

## Counterexamples (real cases the feature must catch)

1. A save claiming pp-002 is solved at its start setting (phases [1, 3]; its witness needs two turns to [2, 2]):
   refused as an outcome mismatch.
2. A save of pp-041 with its fixed chamber 0 at phase 3 instead of its start 2, or with its packet at harmonic 2 (not in
   its allowed list [1, 3]): refused as an invalid play.
3. A kept solution for pp-001 that is the witness of pp-041: its first action, a harmonic turn of packet 0, is refused
   `harmonicLocked` on pp-001 (one allowed harmonic), so it is dropped on restore, the level stays solved, and the
   dropped count is 1.
4. A save of pp-061 at its solving target with 1 move spent (its witness needs 6 turns): refused as an invalid play.

## Impossible states

- A solved outcome with moves above the budget; a play on a locked level; a kept solution for an unsolved level;
  watching a level without a kept solution; a save with a schema above 2 opened; a turned fixed chamber; a harmonic
  outside its packet's list; a phase outside 0 … 3; a setting nearer in moves than in turns; a `failedCommit` naming a
  bead or trap the judgement does not give.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the shared state store, the migration chain, the digest
builder, the R03-G08-07 progress value, the catalog cache or any shared puzzle save, session or persistence piece
instead of using them, or if it copies Bessel Fountain's or Gradient Locksmith's save envelope, size check, restore
checks or experience-core routing where a shared piece can carry them.

## Exit gates

Each gate is proven by a run-check attestation with exit 0 (never by a checkbox):

- Host tests of any new or changed shared piece and of Prism's save, migration, restore, reconciliation, watching,
  completion and privacy audit (`swift test`).
- The seven earlier round-three games unchanged after any shared change or adoption: their host suites with their
  pinned digests, and the package manifest check of each adopting game.
- Simulator tests on iOS 27.2 and 26.5 of the Prism suites and the stills; stills compared across runtimes.
- API baseline and documentation checks; ci-local, the VisualCore host suite, the reference regression in two chunks
  if VisualCore changes, script tests, docs; the catalog check last before record.
- Device items (after ImplementationLock-100): real termination and relaunch, airplane-mode completion, on D1–D3.

## Proposed files (not yet built)

- Shared (VisualCore): L1, a `PuzzleMoveResult` initializer in `VisualCoreExperience/PuzzleSession.swift`, its tests
  (`PuzzleMoveResultTests.swift`), and its adoption in the `perform` of six earlier games' `<Game>Save.swift`
  (Bessel Fountain, Gradient Locksmith, Color Alchemy Spires, Prism Symphony, Ripple Clockwork, Harmonic Archipelago).
- `PhasePrism/Core/PhasePrismSolutions.swift`: Prism's kept solution and trace over the shared rules.
- `PhasePrism/Core/PhasePrismPlay.swift` (edit): a play restored at a checked state.
- `PhasePrism/Scene/PhasePrismSave.swift`: the codes, the catalog cache over `BundledCatalogCache`, the game type, the
  saved state, its canonical JSON, validation and the 1 → 2 step over `PuzzleSave`.
- `PhasePrism/Scene/PhasePrismExperienceCore.swift`: the experience core (actions, digest, snapshot, restore,
  watching, outcome) over the shared puzzle experience core.
- Tests: `CoreTests/PhasePrismSolutionsTests.swift`, `CoreTests/PhasePrismPlayRestoreTests.swift`,
  `CoreTests/PhasePrismPrivacyAuditTests.swift`, `SceneTests/PhasePrismSaveTests.swift`,
  `SceneTests/PhasePrismExperienceCoreTests.swift`, `ExperienceTests/PhasePrismPersistenceStillTests.swift`; fixtures
  `SceneTests/Fixtures/save-fixtures.json`; stills `docs/apps/phase-prism/stills-persistence/`.

## Assumptions

- The R03-G08-07 progress value (schema 1) is the earlier save form: before this feature the game had no other stored
  state, so the only migration step is 1 → 2.
- The shell saves at suspension and at safe points and owns Reset and the recoverable message (shared contract E-05).
- Entitlement is enforced by the shell before the experience opens (E-15); this feature adds nothing to it.
- A witness is played as its moves in order (a phase turn of `chamber.<i>` or a harmonic turn of `harmonic.<p>` by the
  direction), then a commit; the catalog's budgets hold every witness with 2 … 4 moves to spare.
- Lifting a game's piece is acceptable only where that game's bytes, digests and codes stay the same.
