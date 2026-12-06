# Feature Specification: R03-G06-08 — Gradient Locksmith: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g06-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G06-08 (migration ledger, game feature of experience R03-G06) · FR-R03G0608-###,
SC-R03G0608-###, T-R03G0608-###

**Input**: the archived R03-G06-08 `/speckit-specify` prompt (round3.md line 7027) with the canonical overrides of the
invocation. Product intent: "Rotate color wheels around a 3D lock until matching hues align." Feature contract:
"Version profiles, local save and migration; no ads, IAP, subscriptions, image-model dependency or mandatory network."
Math basis: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12, a secondary glyph code; solver basis:
constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G06 inside the single VisualCore app: sources go to the existing Gradient
  Locksmith targets of `Packages/ExperiencesRound03`; no app target, bundle identifier, scheme or store listing. The
  app links the experience and registers it in the catalog only at its integration gate X-R03-G06.
- **Money.** The source's "no IAP" is replaced by the app's one rule: Gradient Locksmith is a premium experience,
  unlocked by the shared USD 1.99 non-consumable through the shared purchase controller (tier `premium`). The game
  itself never asks the store, never shows a price and never takes a payment; the app shell refuses to open it without
  the entitlement. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Shared pieces, reused unchanged:** the experience core contract and its conformance checks, the shared state store
  (one save per experience, atomic replace, quarantine of an unreadable save, "newer schema" refusal), the migration
  chain, the digest builder, the shared level progress (here `LockProgress` of R03-G06-07), and the puzzle save and
  session family of R03-G02-08 … R03-G05-08: `TraceableAction`, `ActionTrace`, `KeptSolution`, `KeptSolutions` with
  the 64-action bound and its replay check and reconciliation, `SolutionWatch` ("Step p of n"), `StrictJSON`,
  `PuzzleCodePrefix`, `PuzzleSaveRefusal`, `PuzzleRuleCode`, `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSave<Game>`
  over `PuzzleGame`, `PuzzleSession<Game>` over `PuzzleSessionGame`, `PuzzleWatching`, the shared experience-core
  routing and restore verdict of R03-G05-08, `GuideSettings.jsonObject` and `SourcePrivacyAudit` in test support.
- **Shared pieces, lifted (owner ruling of 2026-12-03, maximal reuse).** Any part of the save, restore or experience
  core that Gradient Locksmith would otherwise copy from Color Alchemy Spires' or Harmonic Archipelago's R03-G0x-08
  files becomes a shared VisualCore piece (proposal; the exact split is a plan decision, made by the round-three copy
  check). The earlier games adopt it with their save bytes, digests, refusal codes and every test unchanged; where a
  shared form would change one of their bytes, that part stays in the game.
- **Device-only items:** a real app termination and relaunch on D1–D3, and the airplane-mode completion check, after
  ImplementationLock-100. **Owner-only items:** none (no store, signing or account step is needed for this feature).
- **Prior completions (traceability, the last two):**
  - R03-G06-06 (pass 2026-12-06): touch and spatial interaction — dragging a free wheel sector by sector with a live
    preview, tap and depth picking, the bounded orbit camera, the selection highlight variants, the 14-key keyboard map
    and the VoiceOver elements per wheel and pin; 39 pointer transcripts with a pinned interaction digest.
  - R03-G06-07 (pass 2026-12-06): the four-step tutorial and eight idea cards, `LockProgress` (the shared level
    progress with Locksmith's rules: ids "gl-001" … "gl-100", 5 bands of 20, schema 1, canonical JSON, six pinned
    SHA-256 digests), the level list, status sentences, the three-level hint ladder over the solver witness,
    colour-independent clues, the wheel clash clause and the comfort mapping; the shared `GuideHintRoute` and
    `LevelProgress.cardNotes`.

## Clarifications

Facts checked read-only in the committed code on 2026-12-06 (they are the ground the requirements below stand on):

- `GradientLocksmithPlay` has `init(level:)` and `mutating func apply(_:) -> Result<GradientLocksmithState,
  ActionRejected>` only. It has no restoring initializer, and its undo and redo history is private.
- A turn costs one move however many wheels it drags (the drive tree moves every geared follower); undo, redo,
  restart and commit are free.
- A commit judges the offsets with this precedence: `certifiedImpossible` (`failed impossible`), then an open lock
  (`solved`), then `noMovesLeft` (moves spent ≥ budget), then `blocked` with the judgement's one reason (the first unmet
  pin in pin order, else the first conflicting seam place, seam-major then spoke).
- An action whose tick is below the last accepted tick is refused `staleTick`; a turn or commit on an ended level is
  refused `levelEnded`; an action whose control id is not its canonical id (`wheel.<w>`, `undo`, `redo`, `restart`,
  `commit`) is refused `unknownControl`.
- `GradientLocksmithState` holds the level fingerprint, the offsets (`LockOffsets`, one integer per wheel in 0 … S − 1
  for S sectors, `Codable`), the moves spent, the last tick and the status. It is `Equatable` but not `Codable`. Its
  fingerprint covers the level fingerprint, the offsets, the moves spent and the status's canonical text (`playing`,
  `solved`, `blocked pinUnmet <seam> <spoke>`, `blocked conflict <seam> <spoke>`, `failed noMovesLeft`, `failed
  impossible`) and leaves out the last tick.
- `GradientLocksmithAction` is `Codable` (synthesized, for example
  `{"turn":{"control":"wheel.1","direction":1,"tick":3,"wheel":1}}`).
- The catalog has 100 levels "gl-001" … "gl-100": 2 … 6 wheels (117 fixed, 211 free and 72 geared in all), 4 … 12
  sectors, 1 … 10 pins, budgets 5 … 14, witnesses of 1 … 12 turns (each a `[wheel, direction]` pair) with 2 … 4 moves
  to spare, and no certified-impossible level.
- A geared wheel g with driver d and sign σ always satisfies offset_g ≡ start_g + σ · (offset_d − start_d) (mod S),
  because every turn of d moves g by σ times the same step; a fixed wheel never leaves its start offset. These are the
  only offsets a play can reach.
- The R03-G06-07 progress is `LockProgress` (the shared `LevelProgress` with prefix "gl-", 100 levels, 20 per band). It
  has schema 1, canonical JSON, a `last` opened level and typed decode errors.
- Color Alchemy Spires' save is `PuzzleSave<ColorAlchemySpiresGame>` with a 1 → 2 step, its experience core is the
  shared puzzle experience core over the same game type, and its play has a restoring initializer checked by the
  shared restore verdict.

Decisions (taken autonomously under the owner's standing delegation: the safest well-supported option and Color
Alchemy Spires' R03-G05-08 decisions where the game does not differ):

- **Save form.** The payload is schema 2: one JSON object with sorted keys `{"kept", "level", "play", "progress",
  "settings"}`, built with the shared `PuzzleSave` envelope:
  - `level`: the open level id ("gl-001" … "gl-100").
  - `play`: `{"aided", "lastTick", "movesSpent", "offsets", "status"}`, with `offsets` the wheel offsets in wheel order
    and the status in its canonical text.
  - `progress`: the R03-G06-07 progress object.
  - `kept`: an array sorted by level id of `{"actions", "level", "moves"}`.
  - `settings`: `{"clues": "system"|"on"|"off", "tutorial": true|false}`.

  The digest domain is `"r03-g06.gradient-locksmith.v2"`. It covers, in order: the level id, the play fingerprint, the
  aided flag, the progress digest and the kept solutions. Rejected: storing the scene, camera, drag preview or
  selection (presentation, not truth); a `Codable` dump of the state (not canonical, and it would carry the undo and
  redo history). Impact: FR-001, FR-004.
- **Stored status.** Valid only when it is the status a commit at those offsets and moves would give, or `playing`:
  `playing` for any valid offsets with moves spent ≤ budget; `solved` only when the lock is open and the level is not
  certified impossible; `blocked <reason>` only when moves remain and the judgement gives exactly that reason; `failed
  noMovesLeft` only when every move is spent and the lock is closed; `failed impossible` only on a certified-impossible
  level. Anything else is a status mismatch. Rejected: trusting the stored status (a hand-edited save could claim a
  solve). Impact: FR-002; counterexample 1.
- **Valid offsets.** Exactly one offset per wheel, each in 0 … S − 1; every fixed wheel at its start offset; every
  geared wheel at the offset its driver implies (the congruence above). Anything else is an invalid play. Rejected:
  accepting a setting the rules cannot reach (a hand-edited save must not open a lock the drive tree forbids). Impact:
  FR-002; counterexample 2.
- **Migration 1 → 2.** A schema 1 save (the progress alone) opens the progress's `last` level, or "gl-001" when it is
  null, at its start offsets with 0 moves, tick 0, `playing`, not aided, the standard settings and no kept solutions.
  Impact: FR-003; US2/AC1.
- **Kept solution.** The effective actions of the winning play since its last restart: the accepted turns not undone,
  in order, then the solving commit, each in the play's synthesized JSON with sorted keys and ticks renumbered 1 … n,
  kept and screened by the shared `KeptSolutions`. Honest traces hold at most 14 turns + 1 commit = 15 actions in this
  catalog; a trace above the shared bound of 64 is dropped on restore. `moves` is the winning state's moves spent.
  Impact: FR-005, FR-006, FR-011.
- **Aided flag.** The experience core owns the R03-G06-07 hint ladder: `hint.next` advances it (refused
  `r03-g06.watching` while watching); any accepted turn, undo, redo or restart resets its level to 0; the play's aided
  flag is saved as `play.aided` and restored; opening a level starts a new, unaided play; a solve records the level
  unaided only when the play is unaided. The aided flag is in the digest, the ladder level shown is not. Impact:
  FR-001, FR-004, FR-008.
- **Session routing.** Exactly the shared puzzle session's with the prefix `r03-g06`: `level.open n` refused
  `r03-g06.watching` while watching and `r03-g06.locked` when level n is not open, else a fresh unaided play of level n
  (the open level included); `watch.start n` needs a kept solution (else `r03-g06.no-solution`) of any solved level;
  `watch.stop` returns to the play left; a value that is not a whole number is refused `r03-g06.not-whole` first.
  Impact: FR-007, FR-008, FR-012.
- **Proof states.** Every saved state is built from catalog witnesses and named wrong turns, never by writing offsets
  by hand. The restored still is gl-081 after the first 3 turns of its witness; the watching still is the last step of
  gl-041's kept witness solution, compared with the solved witness state drawn directly. Impact: US1; SC-001, SC-008.
- **Reconciling restore.** The shared `PuzzleSave` rule: the strict decode refuses a stale kept solution as
  `r03-g06.save.badSolution`; the reconciling decode, which the shell uses, drops and counts it, keeps the level solved
  and replays the survivors. Impact: FR-006; US3/AC4; counterexample 3.

### Session 2026-12-06

Answered autonomously under the owner's standing delegation (recommended option first, existing project patterns),
each checked read-only in the committed code on 2026-12-06:

- Q: How exactly is "a geared wheel in step with its driver" checked when gears form a chain? → A: Against the chain's
  root, with the level's own `DriveTree` (`root(of:)`, `sign(of:)`): for every geared wheel g with root r (always a free
  wheel, since a fixed wheel never drives), offset_g ≡ start_g + sign(of: g) · (offset_r − start_r) (mod S). This is
  the closed form of what `GradientLocksmithLock.turned` does on every turn of r, so a setting passes exactly when the
  rules can reach it. Rejected: a per-link check (the same set, a second formula to keep in step); a reachability
  search (unbounded work for a fact with a closed form). Impact: FR-002; Edge Cases (chains); counterexample 2.
- Q: What does the restored game show for the selection, a pending drag, the camera and the hint ladder? → A: No
  selection, no pending turn, the authored first view of R03-G06-07 (`SphereFramer` at the current aspect) and hint
  ladder level 0 with the saved aided flag; these are per-session presentation (R03-G06-06 keeps them out of every
  digest). Rejected: saving the camera or selection (presentation in the save; an orbit stored on a phone would be
  wrong on a rotated pad). Impact: FR-001, FR-004; Edge Cases (drag preview).
- Q: Which turn lists build the out-of-moves, blocked and solved states of US1? → A: Named, reproducible lists:
  out of moves is gl-001 with five turns of wheel 1 by −1, then a commit (offset 3 at 5 of 5 moves: `failed
  noMovesLeft`); blocked by an unmet pin is gl-001 with one turn of wheel 1 by −1, then a commit (`blocked pinUnmet 0
  0`); solved is gl-021's witness, then a commit; blocked by a conflict is the first catalog level, in catalog order,
  whose witness minus its last turn, then a commit, judges `blocked conflict`, else the first level where one extra
  turn of the witness's last wheel then a commit does; the host test fails if neither rule finds one, and the plan
  records the level found. Rejected: hand-written offsets (they could show a setting no play reaches). Impact: US1;
  SC-R03G0608-001.
- Q: Which experience snapshot schema does the game write, and where is its schema 1 example registered? → A: Schema
  2 through `PuzzleSave` (the progress-only schema 1 migrates by the 1 → 2 step); the registered schema 1 example that
  the app's migration check restores belongs to the integration packaging gate R03-G06-10, as Color Alchemy Spires'
  did at R03-G05-10, and is not built here. Rejected: registering it now (the app registry does not link the
  experience before X-R03-G06). Impact: FR-003; Exit gates.
- Q: How are the two persistence stills drawn, so that "equal before and after" is a byte comparison? → A: By the
  R03-G06-05 lit drawing at 390 × 844 from the authored first view, clues off, Reduce Motion and Reduce Flashing off,
  the highest quality tier, the same frame time, once from the state before saving and once from the restored (or
  watched) state; the PNGs must be byte-equal within a runtime and within 2/255 per channel across runtimes, and are
  written with `SHA256SUMS` to `docs/apps/gradient-locksmith/stills-persistence/`. Rejected: comparing digests only
  (it would not prove the renderer draws the restored truth). Impact: SC-R03G0608-008.

The prompt's other categories need no new decision: the input model, gesture timing, geometry and shading are
R03-G06-04 … R03-G06-07's and stay unchanged; the level catalog is R03-G06-03's bundled 100 levels; the fallback path is
the shared store's quarantine of an unreadable save and a fresh start; the save is at most 64 KiB and a restore
replays at most 100 × 64 actions.

## Product meaning

A player who paid once can leave Gradient Locksmith at any moment (a call, a swipe home, the system ending the app) and
come back to the same lock, every wheel at the same sector, the same moves left and the same unlocked levels, without a
network, an account or a prompt. Their best openings are kept and can be watched again. Nothing about them leaves the
device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same lock (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, every
wheel's offset, the moves spent, the status and the unlocked levels are exactly as they were.

**Why this priority**: losing a half-opened lock or a solved band is the worst thing a puzzle can do to its player.

**Independent Test**: save the game in 12 states, each built from catalog witnesses and named wrong turns, restore each
into a fresh game, and compare the state digests. The states are: fresh (gl-001), mid-level (gl-081 after 3 witness
turns), a geared follower dragged (gl-041 after its first witness turn), a backward turn (gl-002 after its first
witness turn, direction −1), the largest lock (gl-082 after 5 witness turns), out of moves, blocked by an unmet pin,
blocked by a conflict, solved, all 100 solved, aided by hint level 3, and with tutorial and clue settings changed; the
plan names each level and turn list.

**Acceptance Scenarios**:

1. **Given** level 81 after the first 3 turns of its witness (3 moves spent), **When** the game is saved and restored,
   **Then** the level, every wheel offset, the 3 moves, the status, the progress and the settings are equal and the
   digest is the same.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest (restore is pure).
3. **Given** a restored game, **When** the player undoes, **Then** nothing is undone: the undo history starts empty
   after a restore (shown to the player only through the disabled Undo), and the state is unchanged.
4. **Given** the game is reset, **Then** it equals a fresh game with the same seed and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose progress was written in the earlier form (the R03-G06-07 progress value alone, schema 1) opens the game
after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G06-07 migrate to the current save form and keep their solved,
unaided, card and tutorial facts exactly.

**Acceptance Scenarios**:

1. **Given** a schema 1 save, **When** it is opened, **Then** it becomes a current save with the same progress, the
   last opened level (or gl-001) at its start offsets, default settings and no kept solutions.
2. **Given** a save of a newer schema than the game knows, **Then** it is not opened; the shell shows its recoverable
   message with Reset, and nothing is overwritten until the player chooses Reset.
3. **Given** a damaged save (not JSON, wrong fields, a level id outside the catalog, an offset count other than the
   wheel count, an offset outside 0 … S − 1, a turned fixed wheel, a geared wheel out of step with its driver, more
   moves spent than the budget, a status that the offsets do not give), **Then** it is refused with a typed reason and
   the game offers Reset; it never crashes and never opens a half-read state.

---

### User Story 3 - Best openings are kept and can be watched (Priority: P2)

When the player opens a lock with fewer moves than before, that solution is kept; they can watch any kept solution
again, one turn at a time, and see the pins light as the wheels come into line.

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
2. **Given** all 100 witnesses played in order (each witness pair a turn of that wheel in that direction, then a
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
   64 KiB.
2. **Given** the save, **Then** it contains no clock value, device or user identifier, locale, name or location.

### Edge Cases

- A save whose level is solved and whose offsets open it: restored as solved; no turn or commit is accepted (undo, redo
  and restart stay allowed, the play's rule).
- A save that is out of moves (failed `noMovesLeft`): restored failed; undo is empty, restart is accepted.
- A save of a blocked play (an unmet pin or a conflict): restored blocked with the same reason, still playing.
- A save whose level is locked by the progress (a hand-edited save): refused as a locked level.
- A kept solution longer than 64 actions, or with an action the level refuses: dropped on restore, counted.
- Settings outside their values (a clue choice that is not system, on or off): refused as bad settings.
- A save exactly at 64 KiB is accepted; one byte more is refused as too large before any parsing.
- The player watches a solution and the app is suspended: the save records the play they left, not the watching.
- The player is dragging a wheel (a live preview of the sector it would reach) when the app is suspended: the preview
  is presentation; the save holds the offsets before the drag, and the restored game shows no preview.
- The first action after a restore carries a tick below the stored last tick: refused as a stale tick (the play's
  rule); the shell's step counter continues from the stored tick, so a normal turn is never refused.
- A schema 1 save whose progress fails its own decode (for example a duplicate level): migration fails; the shell shows
  its recoverable message with Reset; the store's quarantine keeps the old file.
- Hint level 3 shown, the app ended and the game restored: the play is still aided, so its solve is not unaided.
- A saved blocked status with every move spent: refused as a status mismatch (a commit there fails `noMovesLeft`).
- An offset of S − 1 is valid; an offset of S or −1 is an invalid play (offsets are stored reduced).
- A geared wheel whose driver is itself geared: valid only when every link of the chain satisfies the congruence.
- `hint.next` on an ended play or with the ladder at level 3: accepted; the ladder stays capped at 3 and the aided flag,
  once set, stays set until another level is opened (a restart keeps it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0608-001**: The game MUST provide a saved state (schema 2) holding: the open level id, the current play
  (every wheel's offset, moves spent, last tick, status, aided flag), the progress value of R03-G06-07, the kept
  solution per solved level, and the settings (tutorial, clues); not the undo history, the watching position, a drag
  preview, the camera or the selection. It MUST be written as one JSON object with sorted keys and no time, identifier
  or device field.
- **FR-R03G0608-002**: Restoring MUST rebuild the play at the stored state and re-check it against the catalog level:
  one offset per wheel, each in 0 … S − 1, every fixed wheel at its start, every geared wheel at the offset its driver
  implies, moves spent within the budget, last tick not negative, the stored status valid for those offsets and moves
  (the status a commit there would give, or `playing`), and the level open under the progress. Any failure refuses the
  restore with a typed reason; nothing is half-restored.
- **FR-R03G0608-003**: Migration MUST bring a schema 1 save (the R03-G06-07 progress value alone) to schema 2 without
  losing a solved, unaided, card or tutorial fact; a save newer than schema 2 MUST be refused as newer (shared store
  behaviour).
- **FR-R03G0608-004**: The state digest MUST cover the level id, the play state fingerprint, the play's aided flag, the
  progress digest and the kept solutions; it MUST NOT cover the settings, the hint level shown, the watching position,
  the undo history, the dropped count, the camera, the selection, a drag preview or the quality tier. Save then restore
  MUST give the same digest.
- **FR-R03G0608-005**: A solve in normal play MUST keep the winning effective actions of that play (the accepted turns
  not undone, in order, then the solving commit) when it spends fewer moves than the kept solution (a tie keeps the old
  one). Watching records nothing.
- **FR-R03G0608-006**: On restore, each kept solution MUST be checked by replaying it on a fresh play of its level (at
  most 64 actions, every action accepted, ending solved); a failing one is dropped and counted, and the level stays
  solved.
- **FR-R03G0608-007**: Watching MUST be a separate mode: start (a level with a kept solution), step (one action), stop
  (back to the play left, unchanged). Watching MUST NOT change the progress, the kept solutions or the play.
- **FR-R03G0608-008**: Every invalid request MUST be refused with a stable reason code and leave the digest unchanged:
  `r03-g06.locked` (opening a locked level), `r03-g06.no-solution` (watching without one), `r03-g06.watch-end` (a step
  past the end), `r03-g06.watching` (a play action while watching), `r03-g06.not-whole` (a value that is not a whole
  number), plus the play's own rule refusals as `r03-g06.<reason>` (for example `r03-g06.staleTick`,
  `r03-g06.fixedWheel`, `r03-g06.gearedWheel`, `r03-g06.budgetExhausted`). A save refusal carries
  `r03-g06.save.<case>` from the shared taxonomy. A solve records the level unaided only when the play is unaided.
- **FR-R03G0608-009**: All 100 levels, the solver and the witnesses MUST come from the game's bundled data; preparing,
  playing, saving, restoring and completing the game MUST need no network, store, account or permission.
- **FR-R03G0608-010**: The game's sources MUST NOT reference network, store, payment, advertising, analytics, tracking
  identifier or account interfaces; the shared automated audit MUST scan them and fail when one appears.
- **FR-R03G0608-011**: The saved state MUST be at most 64 KiB; a larger input MUST be refused before parsing. The
  largest possible save (100 levels solved with kept solutions of their full budget) MUST fit.
- **FR-R03G0608-012**: Reset MUST return the game to a fresh preparation with the same seed and clear only this
  experience's save; the shell's entitlement and other experiences' saves are untouched. Any save, restore or
  experience-core rule Gradient Locksmith shares with an earlier round-three game MUST be a shared VisualCore piece,
  with Harmonic Helix's, Ripple Clockwork's, Prism Symphony's, Harmonic Archipelago's and Color Alchemy Spires' save
  bytes, digests and refusal codes unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards (R03-G06-07). |
| `clues` | system / on / off | system | Draw the colour-independent hue clues (R03-G06-07). |

Actions added by this feature (proposal): `level.open [1 … 100]`, `hint.next`, `watch.start [1 … 100]`, `watch.step`,
`watch.stop`, and the settings `settings.tutorial [0 … 1]`, `settings.clues [0 … 2]`. The play actions (turn, undo,
redo, restart, commit) are R03-G06-01's.

### Key Entities

- **Saved state (schema 2)**: open level id, play state, progress, kept solutions, settings.
- **Kept solution** (shared rule): level id, effective actions since the last restart (at most 15 when honest in this
  catalog: a budget of at most 14 turns plus the commit; more than 64 dropped), moves spent.
- **Restore refusal** (shared taxonomy): typed reason (damaged, too large, newer schema, unknown level, locked level,
  invalid play, status mismatch, bad settings, and bad solution in strict decode only) with a stable code.
- **Watching position** (shared): the solution's action count and the actions applied, read as "Step p of n".
- **Privacy audit** (shared, test support): the list of forbidden interfaces and the sources it scans.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0608-001**: 12 of 12 saved states of US1 restore to the same digest, on the host and on both simulator
  runtimes, and the digests of the 12 saves are equal across the three.
- **SC-R03G0608-002**: 6 of 6 schema 1 progress fixtures of R03-G06-07 migrate with every solved, unaided, card and
  tutorial fact kept.
- **SC-R03G0608-003**: Each of at least 10 malformed saves (one per refusal reason, plus the size limit) is refused with
  its typed reason; none crashes.
- **SC-R03G0608-004**: Playing the 100 stored witnesses through the game solves 100 of 100 levels, keeps 100 solutions,
  and every kept solution replays to a solve.
- **SC-R03G0608-005**: The shared privacy audit scans every source of the game and finds 0 forbidden references;
  seeding one forbidden reference in a test copy makes it fail; the five earlier round-three games' audits still find
  0.
- **SC-R03G0608-006**: The largest save (all 100 solved with full-budget solutions) is at most 64 KiB, and save plus
  restore of it takes under 1 second on the host (measured; not asserted on CI).
- **SC-R03G0608-007**: Watching a kept solution for each of 3 levels (gl-001, gl-041 with a geared wheel and gl-082,
  six wheels of 12 sectors) shows "Step p of n" for every step, ends solved, and leaves the game's digest equal to its
  value before watching.
- **SC-R03G0608-008**: GL stills captured from the real renderer equal their references byte for byte on each runtime:
  a restored mid-level state of gl-081 (after the first 3 turns of its witness) equals the same state before saving,
  and the last step of watching gl-041's kept solution equals the solved witness state of gl-041; the stills of the two
  runtimes differ by at most 2/255 per channel.

## Non-functional guardrails

- Deterministic: no clock, random source, network or device state in the game; the caller passes accessibility flags.
- Bounded: restore work is at most 100 replays of at most 64 actions plus one judgement per level (at most 6 wheels and
  10 pins); the save is ≤ 64 KiB.
- Code-only visuals: stills come from the GL renderer of R03-G06-05, never mockups.
- Shared changes (VisualCore, VisualCoreTestSupport) carry `///` docs, an API baseline update, tests and the reference
  regression in two chunks; the five earlier round-three games' tests and pinned digests are the proof that they
  changed no byte of those games.

## Replay, invalid actions, UI and limits

- **Replay strategy:** kept solutions are effective-action traces replayed on a fresh play of the catalog level; the
  current play is restored by state with re-checked invariants (its undo history is not kept).
- **Invalid action:** refused with its code; the state and digest are unchanged; the UI announces the refusal text.
- **UI:** a Watch control on a solved level with a kept solution; Step and Stop while watching; "Step p of n" as the
  watching value; Undo disabled after a restore until a new action. The shell owns Reset and the recoverable message.
- **Limits:** 100 levels; 2 … 6 wheels, 4 … 12 sectors and 1 … 10 pins per level; budgets 5 … 14 moves; kept solution
  ≤ 64 actions; save ≤ 64 KiB; watching one level at a time.

## Counterexamples (real cases the feature must catch)

1. A save claiming gl-002 is solved at its start offsets (its witness needs two turns, so a pin is unmet there):
   refused as a status mismatch.
2. A save that turns the fixed wheel 0 of gl-041, or sets its geared wheel 2 out of step with its driver wheel 1:
   refused as an invalid play.
3. A kept solution for gl-005 that is the witness of gl-041: its turn of wheel 3 is refused on gl-005's two-wheel lock,
   so it is dropped on restore, the level stays solved, and the dropped count is 1.

## Impossible states

- A solved status with moves spent above the budget; a play on a locked level; a kept solution for an unsolved level;
  watching a level without a kept solution; a save with a schema above 2 opened; a turned fixed wheel; a geared wheel
  out of step with its driver; an offset outside 0 … S − 1; a blocked status naming a seam place the level does not
  have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the shared state store, the migration chain, the digest
builder, the R03-G06-07 progress value or any shared puzzle save, session or persistence piece instead of using them,
or if it copies Color Alchemy Spires' or Harmonic Archipelago's save envelope, restore checks or experience-core
routing where a shared piece can carry them.

## Exit gates

Each gate is proven by a run-check attestation with exit 0 (never by a checkbox):

- Host tests of any new shared piece and of Locksmith's save, migration, restore, reconciliation, watching, completion
  and privacy audit (`swift test`).
- Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires unchanged after any
  adoption: their host suites with their pinned digests, and the package manifest check of each adopting game.
- Simulator tests on iOS 27.2 and 26.5 of the Locksmith suites and the stills; stills compared across runtimes.
- API baseline and documentation checks; ci-local, the VisualCore host suite, the reference regression in two chunks,
  script tests, docs; the catalog check last before record.
- Device items (after ImplementationLock-100): real termination and relaunch, airplane-mode completion, on D1–D3.

## Proposed files (not yet built)

- Shared (VisualCore, plan research D1): `BundledCatalogCache` (VisualCoreSimulation, the once-per-process catalog
  load and the level lookup by id) with its tests.
- Adoption: the catalog caches of Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
  Alchemy Spires delegate to the shared cache with their bytes, digests, codes and names unchanged, and their package
  manifests are rewritten where they exist.
- `GradientLocksmith/Core/GradientLocksmithSolutions.swift`: Locksmith's kept solution and trace over the shared rules.
- `GradientLocksmith/Core/GradientLocksmithPlay.swift` (edit): a play restored at a checked state.
- `GradientLocksmith/Scene/GradientLocksmithSave.swift`: the game type, the saved state, its canonical JSON, validation
  and the 1 → 2 step over `PuzzleSave`.
- `GradientLocksmith/Scene/GradientLocksmithExperienceCore.swift`: the experience core (actions, digest, snapshot,
  restore, watching, outcome) over the shared puzzle experience core.
- Tests: `CoreTests/GradientLocksmithSolutionsTests.swift`, `CoreTests/GradientLocksmithPlayRestoreTests.swift`,
  `CoreTests/GradientLocksmithPrivacyAuditTests.swift`, `SceneTests/GradientLocksmithSaveTests.swift`,
  `SceneTests/GradientLocksmithExperienceCoreTests.swift`,
  `ExperienceTests/GradientLocksmithPersistenceStillTests.swift`; fixtures `SceneTests/Fixtures/save-fixtures.json`.

## Assumptions

- The R03-G06-07 progress value (schema 1) is the earlier save form: before this feature the game had no other stored
  state, so the only migration step is 1 → 2.
- The shell saves at suspension and at safe points and owns Reset and the recoverable message (shared contract E-05).
- Entitlement is enforced by the shell before the experience opens (E-15); this feature adds nothing to it.
- A witness is played as its pairs in order (a turn of `wheel` by `direction`, with the canonical control id), then a
  commit; the catalog's budgets hold every witness with 2 … 4 moves to spare.
- Lifting an earlier game's piece is acceptable only where that game's bytes, digests and codes stay the same.
