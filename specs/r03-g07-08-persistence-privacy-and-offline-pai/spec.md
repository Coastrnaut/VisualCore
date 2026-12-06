# Feature Specification: R03-G07-08 — Bessel Fountain: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g07-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-06

**Status**: Draft

**Ledger gate**: R03-G07-08 (migration ledger, game feature of experience R03-G07) · FR-R03G0708-###,
SC-R03G0708-###, T-R03G0708-###

**Input**: the archived R03-G07-08 `/speckit-specify` prompt with the canonical overrides of the invocation. Product
intent: "Choose radial wave modes that raise a fountain into a target sculpture." Feature contract: "Persist progress,
settings and puzzle state across launches; deliver complete offline premium content; strict privacy." Math basis:
u(t) = Σ A_i sin(ω_i t + φ_i) with quantized frequency ratios and phases (here the shared drum-mode table, each slot
a mode 1 … 5 at a signed integer level); solver basis: bounded integer enumeration of every setting with an exact
judgement of crowns and lids.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G07 inside the single VisualCore app: sources go to the existing Bessel
  Fountain targets of `Packages/ExperiencesRound03`; no app target, bundle identifier, scheme or store listing. The app
  links the experience and registers it in the catalog only at its integration gate X-R03-G07.
- **Money.** The source's "no IAP" is replaced by the app's one rule: Bessel Fountain is a premium experience, unlocked
  by the shared USD 1.99 non-consumable through the shared purchase controller (tier `premium`). The game itself never
  asks the store, never shows a price and never takes a payment; the app shell refuses to open it without the
  entitlement. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Shared pieces, reused unchanged:** the experience core contract and its conformance checks, the shared state store
  (one save per experience, atomic replace, quarantine of an unreadable save, "newer schema" refusal), the migration
  chain, the digest builder, the shared level progress (here `FountainProgress` of R03-G07-07), the load-once catalog
  cache `BundledCatalogCache` (R03-G06-08), and the puzzle save and session family of R03-G02-08 … R03-G06-08:
  `TraceableAction`, `ActionTrace`, `KeptSolution`, `KeptSolutions` with the 64-action bound and its replay check and
  reconciliation, `SolutionWatch` ("Step p of n"), `StrictJSON`, `PuzzleCodePrefix`, `PuzzleSaveRefusal`,
  `PuzzleRuleCode`, `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSave<Game>` over `PuzzleGame`,
  `PuzzleSession<Game>` over `PuzzleSessionGame`, `PuzzleWatching`, the shared experience-core routing and restore
  verdict, `GuideSettings.jsonObject` and `SourcePrivacyAudit` in test support.
- **Shared pieces, lifted (owner ruling of 2026-12-03, maximal reuse).** Any part of the save, restore or experience
  core that Bessel Fountain would otherwise copy from Gradient Locksmith's or Color Alchemy Spires' R03-G0x-08 files
  becomes a shared VisualCore piece (proposal; the exact split is a plan decision, made by the round-three copy check).
  The earlier games adopt it with their save bytes, digests, refusal codes and every test unchanged; where a shared form
  would change one of their bytes, that part stays in the game.
- **Device-only items:** a real app termination and relaunch on D1–D3, and the airplane-mode completion check, after
  ImplementationLock-100. **Owner-only items:** none (no store, signing or account step is needed for this feature).
- **Prior completions (traceability, the last two):**
  - R03-G07-06 (pass 2026-12-06): touch and spatial interaction — dragging a slot's mode or level dial step by step
    with a live preview, tap and depth picking of slots, crowns and lids, the bounded orbit camera, the selection
    highlight variants, the keyboard map and the VoiceOver elements per slot dial and crown; the pointer transcripts
    with their pinned interaction digest.
  - R03-G07-07 (pass 2026-12-06): the multi-step tutorial and idea cards, `FountainProgress` (the shared level
    progress with Fountain's rules: ids "bf-001" … "bf-100", 5 bands of 20, schema 1, canonical JSON, six pinned
    SHA-256 digests), the level list, status sentences, the hint ladder over the solver witness, the
    colour-independent crown and lid clues (the shared `SurfaceClueMark`), the crown accessibility values and the
    comfort mapping.

## Clarifications

Facts checked read-only in the committed code on 2026-12-06 (they are the ground the requirements below stand on):

- `BesselFountainPlay` has `init(level:)` and `mutating func apply(_:) -> Result<BesselFountainState,
  ActionRejected>` only. It has no restoring initializer, and its undo and redo history (`SnapshotHistory`) is
  private.
- A step of a slot's mode or level dial costs one move; undo, redo, restart and commit are free. A step returns the
  status to `playing`, also from `blocked`.
- A commit judges the setting with this precedence (`committedStatus(level:setting:movesSpent:)`, public and static):
  `certifiedImpossible` (`failed impossible`), then a rising fountain (`solved`), then `noMovesLeft` (moves spent ≥
  budget), then `blocked` with the judgement's one reason (the first crown not passed, else the first lid contact).
- An action whose tick is below the last accepted tick is refused `staleTick`; a step or commit on an ended level is
  refused `levelEnded`; an action whose control id is not its canonical id (`slot.<s>.mode`, `slot.<s>.level`, `undo`,
  `redo`, `restart`, `commit`) is refused `unknownControl`. A step is then checked for a fixed slot (`fixedSlot`), the
  mode dial of an amplitude slot (`modeLocked`), the direction (`badDirection`), the budget (`budgetExhausted`), the
  level limit ±L (`levelLimit`) and the pump (`pumpOverrun`: a level step that raises Σ |level| over every slot,
  fixed slots included, above the pump P).
- `BesselFountainState` holds the level fingerprint, the setting (`FountainSetting`, one `DrumTerm` {mode, level} per
  slot in slot order, `Codable`), the moves spent, the last tick and the status. It is `Equatable` but not `Codable`.
  Its fingerprint covers the level fingerprint, every slot's mode and level, the moves spent and the status's
  canonical text (`playing`, `solved`, `blocked crownUnmet <ring>`, `blocked lidContact <lid> <ring>`, `failed
  noMovesLeft`, `failed impossible`) and leaves out the last tick.
- `BesselFountainAction` is `Codable` (synthesized, for example
  `{"step":{"control":"slot.0.level","dial":"level","direction":1,"slot":0,"tick":1}}`).
- The catalog has 100 levels "bf-001" … "bf-100": 1 … 4 slots (35 fixed, 144 amplitude and 65 full in all), 8, 12 or
  16 rings, 1 … 6 crowns, 0 … 4 lids (71 levels have lids), limits 1 … 3, pumps 1 … 10, budgets 5 … 14 (741 in all),
  witnesses of 1 … 12 steps (each a `[slot, dial, direction]` triple; 412 level and 49 mode steps) with 2 … 4 moves to
  spare, and no certified-impossible level.
- A level guarantees Σ |start level| ≤ P. A step never changes a fixed slot or an amplitude slot's mode, keeps every
  mode in its slot's list and every level within −L … L, and is refused when it would raise Σ |level| above P. So the
  settings a play can reach are exactly those with: every fixed slot at its start term, every amplitude slot at its
  start mode, every full slot's mode in its list, every level in −L … L, and Σ |level| ≤ P (any such setting is reached
  by lowering every adjustable level to 0, turning the modes, then raising the levels, never passing its own sum).
- The R03-G07-07 progress is `FountainProgress` (the shared `LevelProgress` with prefix "bf-", 100 levels, 20 per
  band). It has schema 1, canonical JSON, a `last` opened level and typed decode errors.
- Gradient Locksmith's save is `PuzzleSave<GradientLocksmithGame>` with the shared 1 → 2 step, its catalog cache is a
  `BundledCatalogCache`, its experience core is the shared puzzle experience core over the same game type, and its
  play has a restoring initializer checked by the shared restore verdict.
- `PuzzleSave.maxBytes` is 65,536 for every game today.

Decisions (taken autonomously under the owner's standing delegation: the safest well-supported option and Gradient
Locksmith's R03-G06-08 decisions where the game does not differ):

- **Save form.** The payload is schema 2: one JSON object with sorted keys `{"kept", "level", "play", "progress",
  "settings"}`, built with the shared `PuzzleSave` envelope:
  - `level`: the open level id ("bf-001" … "bf-100").
  - `play`: `{"aided", "lastTick", "movesSpent", "setting", "status"}`, with `setting` the `[mode, level]` pairs in
    slot order and the status in its canonical text.
  - `progress`: the R03-G07-07 progress object.
  - `kept`: an array sorted by level id of `{"actions", "level", "moves"}`.
  - `settings`: `{"clues": "system"|"on"|"off", "tutorial": true|false}`.

  The digest domain is `"r03-g07.bessel-fountain.v2"`. It covers, in order: the level id, the play fingerprint, the
  aided flag, the progress digest and the kept solutions. Rejected: storing the scene, camera, drag preview, ripple
  phase or selection (presentation, not truth); a `Codable` dump of the state (not canonical, and it would carry the
  undo and redo history). Impact: FR-001, FR-004.
- **Stored status.** Valid only when it is the status a commit at that setting and moves would give, or `playing`:
  `playing` for any valid setting with moves spent ≤ budget; `solved` only when the fountain rises and the level is not
  certified impossible; `blocked <reason>` only when moves remain and the judgement gives exactly that reason; `failed
  noMovesLeft` only when every move is spent and the fountain does not rise; `failed impossible` only on a
  certified-impossible level. Anything else is a status mismatch. Rejected: trusting the stored status (a hand-edited
  save could claim a solve). Impact: FR-002; counterexample 1.
- **Valid setting.** Exactly one term per slot; every fixed slot at its start term; every amplitude slot at its start
  mode; every full slot's mode in its list; every level in −L … L; Σ |level| ≤ P over every slot. Anything else is an
  invalid play. Rejected: accepting a setting the rules cannot reach (a hand-edited save must not raise a fountain the
  pump forbids). Impact: FR-002; counterexample 2.
- **Migration 1 → 2.** A schema 1 save (the progress alone) opens the progress's `last` level, or "bf-001" when it is
  null, at its start setting with 0 moves, tick 0, `playing`, not aided, the standard settings and no kept solutions
  (the shared step). Impact: FR-003; US2/AC1.
- **Kept solution.** The effective actions of the winning play since its last restart: the accepted steps not undone,
  in order, then the solving commit, each in the play's synthesized JSON with sorted keys and ticks renumbered 1 … n,
  kept and screened by the shared `KeptSolutions`. Honest traces hold at most 14 steps + 1 commit = 15 actions in this
  catalog; a trace above the shared bound of 64 is dropped on restore. `moves` is the winning state's moves spent.
  Impact: FR-005, FR-006, FR-011.
- **Save size limit.** A Bessel Fountain step is longer in JSON than a Locksmith turn (it carries the dial), so the
  largest honest save (all 100 levels solved, each kept solution spending the full budget: 741 steps and 100 commits)
  is about 70.5 KB of kept solutions alone, above the shared 65,536 bytes. The save limit becomes a per-game value of
  the shared `PuzzleSave` with 65,536 as the default (the six earlier games keep it and every byte), and Bessel
  Fountain's is 131,072 bytes (128 KiB), far below the app snapshot limit of 1 MiB. Rejected: shortening the action
  JSON (it is R03-G07-01's synthesized form, pinned in its transcripts); dropping kept solutions to fit (an honest
  best result would be lost); a game-local copy of the size check (a duplicate of the shared envelope). Impact:
  FR-011; SC-006; Edge Cases (size).
- **Aided flag.** The experience core owns the R03-G07-07 hint ladder: `hint.next` advances it (refused
  `r03-g07.watching` while watching); any accepted step, undo, redo or restart resets its level to 0; the play's aided
  flag is saved as `play.aided` and restored; opening a level starts a new, unaided play; a solve records the level
  unaided only when the play is unaided. The aided flag is in the digest, the ladder level shown is not. Impact:
  FR-001, FR-004, FR-008.
- **Session routing.** Exactly the shared puzzle session's with the prefix `r03-g07`: `level.open n` refused
  `r03-g07.watching` while watching and `r03-g07.locked` when level n is not open, else a fresh unaided play of level n
  (the open level included); `watch.start n` needs a kept solution (else `r03-g07.no-solution`) of any solved level;
  `watch.stop` returns to the play left; a value that is not a whole number is refused `r03-g07.not-whole` first.
  Impact: FR-007, FR-008, FR-012.
- **Proof states.** Every saved state is built from catalog witnesses and named wrong steps, never by writing a
  setting by hand. The restored still is bf-081 after the first 3 steps of its witness; the watching still is the last
  step of bf-041's kept witness solution, compared with the solved witness state drawn directly. Impact: US1; SC-001,
  SC-008.
- **Reconciling restore.** The shared `PuzzleSave` rule: the strict decode refuses a stale kept solution as
  `r03-g07.save.badSolution`; the reconciling decode, which the shell uses, drops and counts it, keeps the level solved
  and replays the survivors. Impact: FR-006; US3/AC4; counterexample 3.

### Session 2026-12-06

Answered autonomously under the owner's standing delegation (recommended option first, existing project patterns),
each checked read-only in the committed code on 2026-12-06:

- Q: In what exact form is "a setting the rules can reach" checked on restore? → A: As the closed-form setting check
  of the Clarifications, against the level alone: term count = slot count; a fixed slot equal to its start term; an
  amplitude slot at its start mode; a full slot's mode in its `modes`; every level in −L … L; Σ |level| over every
  slot, fixed slots included, ≤ P. It is exactly the set the play's `stepped` rules reach from a start with
  Σ |start level| ≤ P (a level invariant), so a setting passes exactly when some play reaches it. Rejected: a
  reachability search over the up to 1,000,000 settings (bounded but needless work for a fact with a closed form); a
  per-step replay (the undo history is not saved). Impact: FR-002; counterexample 2; Edge Cases (pump, ±L).
- Q: What does the restored game show for the selection, a pending drag, the camera, the hint ladder and the ripple,
  and how are the two persistence stills drawn? → A: No selection, no pending step, the authored first view of
  R03-G07-07 (`SphereFramer` at the current aspect), hint ladder level 0 with the saved aided flag, and the ripple at
  the caller's frame time (presentation, kept out of every digest by R03-G07-06). The stills are drawn by the
  R03-G07-05 lit drawing at 390 × 844 from that first view, clues off, Reduce Motion and Reduce Flashing off, the
  highest quality tier, frame time 0, once from the state before saving and once from the restored (or watched) state;
  the PNGs must be byte-equal within a runtime and within 2/255 per channel across runtimes, and are written with
  `SHA256SUMS` to `docs/apps/bessel-fountain/stills-persistence/`. Rejected: saving the camera, selection or ripple
  phase (presentation in the save; an orbit stored on a phone would be wrong on a rotated pad); comparing digests only
  (it would not prove the renderer draws the restored truth). Impact: FR-001, FR-004; SC-R03G0708-008.
- Q: Which step lists build the out-of-moves, blocked and solved states of US1? → A: Named, reproducible lists: out of
  moves is bf-001 with level steps of slot 0 by −1, +1, −1, +1, −1, then a commit (level −1 at 5 of 5 moves: `failed
  noMovesLeft`); blocked by an unmet crown is bf-001 with one level step of slot 0 by −1, then a commit (`blocked
  crownUnmet 3`, the catalog's stored contrast reason `crown.3`); solved is bf-021's witness, then a commit; blocked by
  a lid contact is the first catalog level, in catalog order, whose witness minus its last step, then a commit, judges
  `blocked lidContact`, else the first level where, after its whole witness, one more accepted level step (slots in
  order, +1 before −1) then a commit does; the host test fails if neither rule finds one, and the plan records the
  level found (no catalog contrast is a lid reason: all 100 are crown reasons). Rejected: hand-written settings (they
  could show a setting no play reaches). Impact: US1; SC-R03G0708-001.
- Q: Which experience snapshot schema does the game write, and where is its schema 1 example registered? → A: Schema 2
  through `PuzzleSave` (the progress-only schema 1 migrates by the shared 1 → 2 step); the registered schema 1 example
  that the app's migration check restores belongs to the integration packaging gate R03-G07-10, as Gradient
  Locksmith's did at R03-G06-10, and is not built here. Rejected: registering it now (the app registry does not link
  the experience before X-R03-G07). Impact: FR-003; Exit gates.
- Q: What shape does the per-game save limit take in the shared save? → A: `PuzzleGame` gains one requirement, `static
  var maxSaveBytes: Int`, with a protocol-extension default of 65,536; `PuzzleSave.maxBytes` (today a fixed 65,536)
  returns `Game.maxSaveBytes`, and the size check stays the shared `PuzzleSaveParts.object(_:maxBytes:…)` before any
  parsing. The six earlier games declare nothing and keep 65,536 and every byte; Bessel Fountain's game type declares
  131,072. The app's snapshot limit (`ExperienceSnapshot.maxBytes`, 1,048,576) and the storage quota (16 MiB) hold it.
  Rejected: raising the shared default for all games (it would change the earlier games' `tooLarge` boundary and their
  tests); a game-side check before the shared one (two size rules). Impact: FR-011, FR-012; SC-R03G0708-006.

## Product meaning

A player who paid once can leave Bessel Fountain at any moment (a call, a swipe home, the system ending the app) and
come back to the same basin, every slot at the same mode and level, the same moves left and the same unlocked levels,
without a network, an account or a prompt. Their best fountains are kept and can be watched rising again. Nothing about
them leaves the device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same fountain (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, every
slot's mode and level, the moves spent, the status and the unlocked levels are exactly as they were.

**Why this priority**: losing a half-tuned fountain or a solved band is the worst thing a puzzle can do to its player.

**Independent Test**: save the game in 12 states, each built from catalog witnesses and named wrong steps, restore each
into a fresh game, and compare the state digests. The states are: fresh (bf-001), mid-level (bf-081 after 3 witness
steps), a mode turned (bf-041 after its first 2 witness steps, the second a mode step), a backward step (bf-002 after
its first witness step, direction −1), the largest basin (bf-084 after 4 witness steps: 4 slots, 16 rings), out of
moves, blocked by an unmet crown, blocked by a lid contact, solved, all 100 solved, aided by hint level 3, and with
tutorial and clue settings changed; Session 2026-12-06 names each step list.

**Acceptance Scenarios**:

1. **Given** level 81 after the first 3 steps of its witness (3 moves spent), **When** the game is saved and restored,
   **Then** the level, every slot's mode and level, the 3 moves, the status, the progress and the settings are equal
   and the digest is the same.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest (restore is pure).
3. **Given** a restored game, **When** the player undoes, **Then** nothing is undone: the undo history starts empty
   after a restore (shown to the player only through the disabled Undo), and the state is unchanged.
4. **Given** the game is reset, **Then** it equals a fresh game with the same seed and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose progress was written in the earlier form (the R03-G07-07 progress value alone, schema 1) opens the game
after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G07-07 migrate to the current save form and keep their solved,
unaided, card and tutorial facts exactly.

**Acceptance Scenarios**:

1. **Given** a schema 1 save, **When** it is opened, **Then** it becomes a current save with the same progress, the
   last opened level (or bf-001) at its start setting, default settings and no kept solutions.
2. **Given** a save of a newer schema than the game knows, **Then** it is not opened; the shell shows its recoverable
   message with Reset, and nothing is overwritten until the player chooses Reset.
3. **Given** a damaged save (not JSON, wrong fields, a level id outside the catalog, a term count other than the slot
   count, a turned fixed slot, a changed amplitude mode, a full slot's mode outside its list, a level beyond ±L, a
   setting over the pump, more moves spent than the budget, a status that the setting does not give), **Then** it is
   refused with a typed reason and the game offers Reset; it never crashes and never opens a half-read state.

---

### User Story 3 - Best fountains are kept and can be watched (Priority: P2)

When the player raises a fountain with fewer moves than before, that solution is kept; they can watch any kept solution
again, one step at a time, and see the crest climb through the crowns.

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
2. **Given** all 100 witnesses played in order (each witness triple a step of that slot's dial in that direction, then
   a commit), **Then** every level solves within its budget and the level list reports all solved.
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
   128 KiB.
2. **Given** the save, **Then** it contains no clock value, device or user identifier, locale, name or location.

### Edge Cases

- A save whose level is solved and whose setting raises the fountain: restored as solved; no step or commit is accepted
  (undo, redo and restart stay allowed, the play's rule).
- A save that is out of moves (failed `noMovesLeft`): restored failed; undo is empty, restart is accepted.
- A save of a blocked play (an unmet crown or a lid contact): restored blocked with the same reason, still playing.
- A save whose level is locked by the progress (a hand-edited save): refused as a locked level.
- A kept solution longer than 64 actions, or with an action the level refuses: dropped on restore, counted.
- Settings outside their values (a clue choice that is not system, on or off): refused as bad settings.
- A save exactly at 131,072 bytes is accepted; one byte more is refused as too large before any parsing.
- The player watches a solution and the app is suspended: the save records the play they left, not the watching.
- The player is dragging a dial (a live preview of the step it would make) when the app is suspended: the preview is
  presentation; the save holds the setting before the drag, and the restored game shows no preview.
- The first action after a restore carries a tick below the stored last tick: refused as a stale tick (the play's
  rule); the shell's step counter continues from the stored tick, so a normal step is never refused.
- A schema 1 save whose progress fails its own decode (for example a duplicate level): migration fails; the shell shows
  its recoverable message with Reset; the store's quarantine keeps the old file.
- Hint level 3 shown, the app ended and the game restored: the play is still aided, so its solve is not unaided.
- A saved blocked status with every move spent: refused as a status mismatch (a commit there fails `noMovesLeft`).
- A setting with Σ |level| exactly P is valid; P + 1 is an invalid play, also when every single level is within ±L.
- A level of exactly ±L is valid; ±(L + 1) is an invalid play.
- `hint.next` on an ended play or with the ladder at level 3: accepted; the ladder stays capped at 3 and the aided flag,
  once set, stays set until another level is opened (a restart keeps it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0708-001**: The game MUST provide a saved state (schema 2) holding: the open level id, the current play
  (every slot's mode and level, moves spent, last tick, status, aided flag), the progress value of R03-G07-07, the kept
  solution per solved level, and the settings (tutorial, clues); not the undo history, the watching position, a drag
  preview, the camera, the ripple phase or the selection. It MUST be written as one JSON object with sorted keys and no
  time, identifier or device field.
- **FR-R03G0708-002**: Restoring MUST rebuild the play at the stored state and re-check it against the catalog level:
  one term per slot, every fixed slot at its start term, every amplitude slot at its start mode, every full slot's mode
  in its list, every level in −L … L, Σ |level| ≤ P, moves spent within the budget, last tick not negative, the stored
  status valid for that setting and those moves (the status a commit there would give, or `playing`), and the level
  open under the progress. Any failure refuses the restore with a typed reason; nothing is half-restored.
- **FR-R03G0708-003**: Migration MUST bring a schema 1 save (the R03-G07-07 progress value alone) to schema 2 without
  losing a solved, unaided, card or tutorial fact; a save newer than schema 2 MUST be refused as newer (shared store
  behaviour).
- **FR-R03G0708-004**: The state digest MUST cover the level id, the play state fingerprint, the play's aided flag, the
  progress digest and the kept solutions; it MUST NOT cover the settings, the hint level shown, the watching position,
  the undo history, the dropped count, the camera, the selection, a drag preview, the ripple phase or the quality tier.
  Save then restore MUST give the same digest.
- **FR-R03G0708-005**: A solve in normal play MUST keep the winning effective actions of that play (the accepted steps
  not undone, in order, then the solving commit) when it spends fewer moves than the kept solution (a tie keeps the old
  one). Watching records nothing.
- **FR-R03G0708-006**: On restore, each kept solution MUST be checked by replaying it on a fresh play of its level (at
  most 64 actions, every action accepted, ending solved); a failing one is dropped and counted, and the level stays
  solved.
- **FR-R03G0708-007**: Watching MUST be a separate mode: start (a level with a kept solution), step (one action), stop
  (back to the play left, unchanged). Watching MUST NOT change the progress, the kept solutions or the play.
- **FR-R03G0708-008**: Every invalid request MUST be refused with a stable reason code and leave the digest unchanged:
  `r03-g07.locked` (opening a locked level), `r03-g07.no-solution` (watching without one), `r03-g07.watch-end` (a step
  past the end), `r03-g07.watching` (a play action while watching), `r03-g07.not-whole` (a value that is not a whole
  number), plus the play's own rule refusals as `r03-g07.<reason>` (for example `r03-g07.staleTick`,
  `r03-g07.fixedSlot`, `r03-g07.modeLocked`, `r03-g07.pumpOverrun`, `r03-g07.budgetExhausted`). A save refusal
  carries `r03-g07.save.<case>` from the shared taxonomy. A solve records the level unaided only when the play is
  unaided.
- **FR-R03G0708-009**: All 100 levels, the solver and the witnesses MUST come from the game's bundled data; preparing,
  playing, saving, restoring and completing the game MUST need no network, store, account or permission.
- **FR-R03G0708-010**: The game's sources MUST NOT reference network, store, payment, advertising, analytics, tracking
  identifier or account interfaces; the shared automated audit MUST scan them and fail when one appears.
- **FR-R03G0708-011**: The saved state MUST be at most 131,072 bytes (Bessel Fountain's per-game limit of the shared
  save, see Decisions); a larger input MUST be refused before parsing. The largest honest save (100 levels solved with
  kept solutions of their full budget) MUST fit. The six earlier round-three games keep the 65,536-byte limit.
- **FR-R03G0708-012**: Reset MUST return the game to a fresh preparation with the same seed and clear only this
  experience's save; the shell's entitlement and other experiences' saves are untouched. Any save, restore or
  experience-core rule Bessel Fountain shares with an earlier round-three game MUST be a shared VisualCore piece, with
  Harmonic Helix's, Ripple Clockwork's, Prism Symphony's, Harmonic Archipelago's, Color Alchemy Spires' and Gradient
  Locksmith's save bytes, digests and refusal codes unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards (R03-G07-07). |
| `clues` | system / on / off | system | Draw the colour-independent crown and lid clues (R03-G07-07). |

Actions added by this feature (proposal): `level.open [1 … 100]`, `hint.next`, `watch.start [1 … 100]`, `watch.step`,
`watch.stop`, and the settings `settings.tutorial [0 … 1]`, `settings.clues [0 … 2]`. The play actions (step, undo,
redo, restart, commit) are R03-G07-01's.

### Key Entities

- **Saved state (schema 2)**: open level id, play state, progress, kept solutions, settings.
- **Kept solution** (shared rule): level id, effective actions since the last restart (at most 15 when honest in this
  catalog: a budget of at most 14 steps plus the commit; more than 64 dropped), moves spent.
- **Restore refusal** (shared taxonomy): typed reason (damaged, too large, newer schema, unknown level, locked level,
  invalid play, status mismatch, bad settings, and bad solution in strict decode only) with a stable code.
- **Watching position** (shared): the solution's action count and the actions applied, read as "Step p of n".
- **Privacy audit** (shared, test support): the list of forbidden interfaces and the sources it scans.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0708-001**: 12 of 12 saved states of US1 restore to the same digest, on the host and on both simulator
  runtimes, and the digests of the 12 saves are equal across the three.
- **SC-R03G0708-002**: 6 of 6 schema 1 progress fixtures of R03-G07-07 migrate with every solved, unaided, card and
  tutorial fact kept.
- **SC-R03G0708-003**: Each of at least 10 malformed saves (one per refusal reason, plus the size limit) is refused with
  its typed reason; none crashes.
- **SC-R03G0708-004**: Playing the 100 stored witnesses through the game solves 100 of 100 levels, keeps 100 solutions,
  and every kept solution replays to a solve.
- **SC-R03G0708-005**: The shared privacy audit scans every source of the game and finds 0 forbidden references;
  seeding one forbidden reference in a test copy makes it fail; the six earlier round-three games' audits still find
  0.
- **SC-R03G0708-006**: The largest honest save (all 100 solved with full-budget solutions) is at most 131,072 bytes
  (measured exactly by the test), and save plus restore of it takes under 1 second on the host (measured; not asserted
  on CI). The six earlier games' saves are still refused above 65,536 bytes.
- **SC-R03G0708-007**: Watching a kept solution for each of 3 levels (bf-001, bf-041 with a mode step and bf-084, four
  slots on 16 rings) shows "Step p of n" for every step, ends solved, and leaves the game's digest equal to its value
  before watching.
- **SC-R03G0708-008**: GL stills captured from the real renderer equal their references byte for byte on each runtime:
  a restored mid-level state of bf-081 (after the first 3 steps of its witness) equals the same state before saving,
  and the last step of watching bf-041's kept solution equals the solved witness state of bf-041; the stills of the two
  runtimes differ by at most 2/255 per channel.

## Non-functional guardrails

- Deterministic: no clock, random source, network or device state in the game; the caller passes accessibility flags
  and the frame time.
- Bounded: restore work is at most 100 replays of at most 64 actions plus one judgement per level (at most 4 slots, 16
  rings, 6 crowns and 4 lids); the save is ≤ 128 KiB.
- Code-only visuals: stills come from the GL renderer of R03-G07-05 and R03-G07-07, never mockups.
- Shared changes (VisualCore, VisualCoreTestSupport) carry `///` docs, an API baseline update, tests and the reference
  regression in two chunks; the six earlier round-three games' tests and pinned digests are the proof that they changed
  no byte of those games.

## Replay, invalid actions, UI and limits

- **Replay strategy:** kept solutions are effective-action traces replayed on a fresh play of the catalog level; the
  current play is restored by state with re-checked invariants (its undo history is not kept).
- **Invalid action:** refused with its code; the state and digest are unchanged; the UI announces the refusal text.
- **UI:** a Watch control on a solved level with a kept solution; Step and Stop while watching; "Step p of n" as the
  watching value; Undo disabled after a restore until a new action. The shell owns Reset and the recoverable message.
- **Limits:** 100 levels; 1 … 4 slots, 8 … 16 rings, 1 … 6 crowns and 0 … 4 lids per level; budgets 5 … 14 moves; kept
  solution ≤ 64 actions; save ≤ 128 KiB; watching one level at a time.

## Counterexamples (real cases the feature must catch)

1. A save claiming bf-002 is solved at its start setting (its witness needs two level steps, so its crown is not passed
   there): refused as a status mismatch.
2. A save of bf-084 that sets its fixed slot 2 to level 0, or that raises its adjustable levels to Σ |level| = 7 over
   its pump of 6 (each level within ±2): refused as an invalid play.
3. A kept solution for bf-001 that is the witness of bf-041: its first step is accepted, its mode step of slot 1 is
   refused on bf-001's one-slot basin, so it is dropped on restore, the level stays solved, and the dropped count is 1.

## Impossible states

- A solved status with moves spent above the budget; a play on a locked level; a kept solution for an unsolved level;
  watching a level without a kept solution; a save with a schema above 2 opened; a turned fixed slot; an amplitude slot
  at another mode; a mode outside its slot's list; a level beyond ±L; a setting over the pump; a blocked status naming
  a ring or lid the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the shared state store, the migration chain, the digest
builder, the R03-G07-07 progress value, the catalog cache or any shared puzzle save, session or persistence piece
instead of using them, or if it copies Gradient Locksmith's or Color Alchemy Spires' save envelope, size check, restore
checks or experience-core routing where a shared piece can carry them.

## Exit gates

Each gate is proven by a run-check attestation with exit 0 (never by a checkbox):

- Host tests of any new or changed shared piece and of Fountain's save, migration, restore, reconciliation, watching,
  completion and privacy audit (`swift test`).
- Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires and Gradient Locksmith
  unchanged after any shared change or adoption: their host suites with their pinned digests, and the package manifest
  check of each adopting game.
- Simulator tests on iOS 27.2 and 26.5 of the Fountain suites and the stills; stills compared across runtimes.
- API baseline and documentation checks; ci-local, the VisualCore host suite, the reference regression in two chunks,
  script tests, docs; the catalog check last before record.
- Device items (after ImplementationLock-100): real termination and relaunch, airplane-mode completion, on D1–D3.

## Proposed files (not yet built)

- Shared (VisualCore): the per-game save size limit (`PuzzleGame.maxSaveBytes`, default 65,536) in
  `PuzzleSave.swift` with its tests `PuzzleSaveLimitTests.swift`; the plan's copy check found no further lift.
- `BesselFountain/Core/BesselFountainSolutions.swift`: Fountain's kept solution and trace over the shared rules.
- `BesselFountain/Core/BesselFountainPlay.swift` (edit): a play restored at a checked state.
- `BesselFountain/Scene/BesselFountainSave.swift`: the codes, the catalog cache over `BundledCatalogCache`, the game
  type, the saved state, its canonical JSON, validation and the 1 → 2 step over `PuzzleSave`.
- `BesselFountain/Scene/BesselFountainExperienceCore.swift`: the experience core (actions, digest, snapshot, restore,
  watching, outcome) over the shared puzzle experience core.
- Tests: `CoreTests/BesselFountainSolutionsTests.swift`, `CoreTests/BesselFountainPlayRestoreTests.swift`,
  `CoreTests/BesselFountainPrivacyAuditTests.swift`, `SceneTests/BesselFountainSaveTests.swift`,
  `SceneTests/BesselFountainExperienceCoreTests.swift`,
  `ExperienceTests/BesselFountainPersistenceStillTests.swift`; fixtures `SceneTests/Fixtures/save-fixtures.json`;
  stills `docs/apps/bessel-fountain/stills-persistence/`.

## Assumptions

- The R03-G07-07 progress value (schema 1) is the earlier save form: before this feature the game had no other stored
  state, so the only migration step is 1 → 2.
- The shell saves at suspension and at safe points and owns Reset and the recoverable message (shared contract E-05).
- Entitlement is enforced by the shell before the experience opens (E-15); this feature adds nothing to it.
- A witness is played as its triples in order (a step of `dial` of `slot` by `direction`, with the canonical control
  id), then a commit; the catalog's budgets hold every witness with 2 … 4 moves to spare.
- The app snapshot limit (1 MiB) and the shared storage quota (16 MiB) accept a 128 KiB experience payload (checked
  in code, Session 2026-12-06).
- Lifting an earlier game's piece, or making a shared limit a per-game value, is acceptable only where that game's
  bytes, digests and codes stay the same.
