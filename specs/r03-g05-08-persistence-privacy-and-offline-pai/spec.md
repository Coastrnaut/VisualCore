# Feature Specification: R03-G05-08 — Color Alchemy Spires: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g05-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-05

**Status**: Draft

**Ledger gate**: R03-G05-08 (migration ledger, game feature of experience R03-G05) · FR-R03G0508-###,
SC-R03G0508-###, T-R03G0508-###

**Input**: the archived R03-G05-08 `/speckit-specify` prompt (round3.md line 5962) with the canonical overrides of the
invocation. Product intent: "Stack color-transforming towers to turn incoming beams into a target spectrum." Feature
contract: "Version profiles, local save and migration; no ads, IAP, subscriptions, image-model dependency or mandatory
network." Math basis: discrete hue index h in Z_12, edge transfer h_next = (h + δ) mod 12, a secondary glyph code;
solver basis: constraint propagation and backtracking with a uniqueness proof.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G05 inside the single VisualCore app: sources go to the existing Color
  Alchemy Spires targets of `Packages/ExperiencesRound03`; no app target, bundle identifier, scheme or store listing.
  The app links the experience and registers it in the catalog only at its integration gate X-R03-G05.
- **Money.** The source's "no IAP" is replaced by the app's one rule: Color Alchemy Spires is a premium experience,
  unlocked by the shared USD 1.99 non-consumable through the shared purchase controller (tier `premium`). The game
  itself never asks the store, never shows a price and never takes a payment; the app shell refuses to open it without
  the entitlement. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Shared pieces, reused unchanged:** the experience core contract and its conformance checks, the shared state store
  (one save per experience, atomic replace, quarantine of an unreadable save, "newer schema" refusal), the migration
  chain, the digest builder, the shared level progress (here `SpireProgress` of R03-G05-07), and the puzzle save and
  session family built at R03-G02-08 … R03-G04-10: `TraceableAction`, `ActionTrace`, `KeptSolution`, `KeptSolutions`
  with the 64-action bound, `SolutionWatch` ("Step p of n"), `StrictJSON`, `PuzzleCodePrefix`, `PuzzleSaveRefusal`,
  `PuzzleRuleCode`, `PuzzleSaveParts`, `PuzzleCoreParts`, `PuzzleSave<Game>` over `PuzzleGame`, `PuzzleSession<Game>`
  over `PuzzleSessionGame`, `PuzzleWatching`, `GuideSettings.jsonObject` and `SourcePrivacyAudit` in test support.
- **Shared pieces, lifted (owner ruling of 2026-12-03, maximal reuse).** Any part of the save, restore or experience
  core that Color Alchemy Spires would otherwise copy from Harmonic Archipelago's or Prism Symphony's R03-G0x-08 files
  becomes a shared VisualCore piece (proposal; the exact split is a plan decision). The earlier games adopt it with
  their save bytes, digests, refusal codes and every test unchanged; where a shared form would change one of their
  bytes, that part stays in the game.
- **Device-only items:** a real app termination and relaunch on D1–D3, and the airplane-mode completion check, after
  ImplementationLock-100. **Owner-only items:** none (no store, signing or account step is needed for this feature).
- **Prior completions (traceability, the last two):**
  - R03-G05-06 (pass 2026-12-05): the pure interaction controller on the shared `CarryGesture`, the shared
    `SelectionHighlight`, `SceneInputRanges` and `SceneInputHost`, the 22-binding keyboard map and VoiceOver elements,
    typed refusal announcements, the UIKit input view and the highlight variant programs; 40 transcripts with a pinned
    digest.
  - R03-G05-07 (pass 2026-12-05): the four-step tutorial and the idea cards, `SpireProgress` (the shared level
    progress with Spires' rules, schema 1, canonical JSON, six pinned SHA-256 digests), the level list, status
    sentences and the three-level hint ladder proven by first moves (100/100), colour-independent beam hue clues, the
    comfort mapping and an aspect-aware first view (200/200); the shared `HueClueUniforms`, `GuideSentences` and
    tutorial pieces.

## Clarifications

### Session 2026-12-05

Answered autonomously under the owner's standing delegation: the safest well-supported option, existing project
patterns, and Harmonic Archipelago's R03-G04-08 decisions where the game does not differ. Facts were checked read-only
in the committed code on 2026-12-05:

- `ColorAlchemySpiresPlay` has `init(level:)` and `mutating func apply(_:) -> Result<ColorAlchemySpiresState,
  ActionRejected>` only. It has no restoring initializer, and its undo and redo stacks are private.
- A place and a lift cost one move each; undo, redo, restart and commit are free.
- A commit judges the stacks with this precedence: `certifiedImpossible` (`failed impossible`), then solved, then
  `noMovesLeft` (moves spent ≥ budget), then `blocked` with the judgement's one reason (the first beam that arrives
  with a wrong hue, else the first same-height conflict in pair order, at its lowest height).
- An action whose tick is below the last accepted tick is refused `staleTick`; a place, lift or commit on an ended
  level is refused `levelEnded`.
- `ColorAlchemySpiresState` holds the level fingerprint, the stacks (`SpireStacks`, one bottom-to-top list of disc
  kinds per cell, `Codable`), the tray left (derived from the stacks), the moves spent, the last tick and the status.
  It is `Equatable` but not `Codable`. Its fingerprint covers the level fingerprint, the stacks, the tray left, the
  moves spent and the status's canonical text (`playing`, `solved`, `blocked hue <beam>`, `blocked conflict <first>
  <second> <height>`, `failed noMovesLeft`, `failed impossible`) and leaves out the last tick.
- `ColorAlchemySpiresAction` is `Codable` (synthesized, for example `{"place":{"cell":4,"kind":1,"tick":3}}`).
- The catalog has 100 levels "cas-001" … "cas-100", 6 … 16 cells, heights 1 … 2 in use, budgets 5 … 13, witnesses
  of 1 … 11 moves (each move a `[cell, kind]` pair, kind −1 a lift), and no certified-impossible level.
- The R03-G05-07 progress is `SpireProgress` (the shared `LevelProgress` with Spires' level rules: prefix "cas-", 100
  levels, 20 per band). It has schema 1, canonical JSON, a `last` opened level and typed decode errors.
- Harmonic Archipelago's save is `PuzzleSave<HarmonicArchipelagoGame>` and its experience core a `PuzzleSession` over
  the same game type; its play has `init?(level:restoring:)` checked by a `restoreCheck(level:state:)`.

- Q: What exactly is the save form and the digest? → A: The payload is schema 2: one JSON object with sorted keys
  `{"kept", "level", "play", "progress", "settings"}`, built with the shared `PuzzleSave` envelope. The fields are:
  - `level`: the open level id ("cas-001" … "cas-100").
  - `play`: `{"aided", "lastTick", "movesSpent", "stacks", "status"}`, with `stacks` the per-cell disc lists (bottom
    to top) and the status in its canonical text. The tray left is not stored: it is derived from the stacks.
  - `progress`: the R03-G05-07 progress object.
  - `kept`: an array sorted by level id of `{"actions", "level", "moves"}`.
  - `settings`: `{"clues": "system"|"on"|"off", "tutorial": true|false}`.

  The digest domain is `"r03-g05.color-alchemy-spires.v2"`. It covers, in order: the level id, the play fingerprint,
  the aided flag, the progress digest and the kept solutions.

  Rejected:
  - storing the scene, camera, carried disc, armed kind or selection (presentation, not truth);
  - storing the tray left (a second copy of a derived fact that could disagree with the stacks);
  - a `Codable` dump of the state (not canonical, and it would carry the stacks of undo and redo).

  Impact: FR-001, FR-004.
- Q: Which stored statuses are valid for the stored stacks and moves on restore? → A: The status a commit at those
  stacks and moves would give, or `playing`:
  - `playing` is valid for any valid stacks with moves spent ≤ budget.
  - `solved` only when the judge solves the stacks and the level is not certified impossible.
  - `blocked <reason>` only when moves remain and the judge gives exactly that one reason.
  - `failed noMovesLeft` only when every move is spent and the judge does not solve.
  - `failed impossible` only on a certified-impossible level.

  Any other status on otherwise valid values is a status mismatch.

  Rejected:
  - trusting the stored status (a hand-edited save could claim a solve);
  - re-judging `playing` saves (a play before its commit has no judged status).

  Impact: FR-002; Edge Cases; counterexample 1.
- Q: Which stacks are valid? → A: Exactly one stack per cell of the level; a rock's stack empty; a fixed spire's stack
  equal to the level's; a plinth's stack 0 … heights discs, each a kind index of the tray; and for every kind, the
  discs of that kind on plinths at most the kind's count (so the derived tray left is never negative). Anything else
  is an invalid play.

  Rejected: accepting a stack that only the shell could not have made (a hand-edited save must not open a board the
  rules cannot reach).

  Impact: FR-002; Edge Cases; counterexample 2.
- Q: Which level does a migrated schema 1 save open? → A: The progress's `last` opened level, or "cas-001" when it is
  null. The level opens at its start stacks (`ColorAlchemySpiresPlay(level:)`), with 0 moves, tick 0, `playing`, not
  aided, the standard settings and no kept solutions. This is the 1 → 2 step of the earlier round-three games.

  Rejected:
  - the highest open level (it would move a player away from the level they last chose);
  - always level 1 (it would lose the `last` fact).

  Impact: FR-003; US2/AC1.
- Q: How is a kept solution written, and what is its bound? → A: It holds the effective actions of the winning play
  since its last restart: the accepted places and lifts not undone, in order, then the solving commit. Each action is
  the play's own synthesized JSON with sorted keys (for example `{"place":{"cell":4,"kind":1,"tick":2}}`,
  `{"lift":{"cell":3,"tick":3}}` and `{"commit":{"tick":4}}`), with ticks renumbered 1 … n, kept and screened by the
  shared `KeptSolutions`.

  Honest traces hold at most 13 moves + 1 commit = 14 actions in this catalog. Any trace above the shared bound of 64
  actions is dropped on restore. `moves` is the winning state's moves spent.

  Rejected:
  - the raw record list (unbounded);
  - the catalog's witness moves (they would lose the player's own path);
  - a Spires-only bound of 14 (it would differ from the shared rule).

  Impact: FR-005, FR-006, FR-011.
- Q: Who keeps the R03-G05-07 "aided" rule across a restore? → A: The experience core owns the shared hint ladder:
  - `hint.next` advances it, and is refused `r03-g05.watching` while watching.
  - Any accepted place, lift, undo, redo or restart resets its level to 0.
  - The play's aided flag is saved as `play.aided` and restored; opening a level starts a new, unaided play.
  - A solve records the level unaided only when the play is unaided.

  The aided flag is in the digest; the ladder level shown is not.

  Rejected:
  - leaving hints to the shell (a hint level 3, a kill and a restore would launder an aided solve);
  - saving the ladder level (no player value).

  Impact: FR-001, FR-004, FR-008; Edge Cases.

- Q: How do opening a level, watching and the shared session's order of refusals behave for Spires? → A: Exactly as
  the shared `PuzzleSession` already defines them, with Spires' prefix `r03-g05`:
  - `level.open n` is refused `r03-g05.watching` while watching and `r03-g05.locked` when level n is not open; else it
    starts a fresh, unaided play of level n at its start stacks with a new trace and hint ladder, the current level
    included (reopening the open level is the way to clear the aided flag).
  - `watch.start n` needs a kept solution of level n (else `r03-g05.no-solution`) and may watch any solved level, not
    only the open one; `watch.stop` returns to the play left.
  - A value that is not a whole number is refused `r03-g05.not-whole` before any game rule.

  Rejected: a Spires-only routing (it would copy the session), and reopening the open level as a no-op (the aided flag
  could then never be cleared without a solve elsewhere).

  Impact: FR-007, FR-008, FR-012.
- Q: Which saved states and stills prove US1 and SC-R03G0508-008, concretely? → A: Every state is built from catalog
  witnesses and named wrong moves, never by hand-writing stacks, so each is a state the rules can reach:
  - the 12 states of US1 are fresh (cas-001 start), mid-level (cas-081 after its first 3 witness moves), after a place
    and after a lift (a witness prefix ending in each), a two-high stack (a level of height 2 after a stacking move),
    out of moves, blocked by a wrong hue, blocked by a conflict, solved, all 100 solved, aided by hint level 3, and
    changed settings; the plan names each level and move list;
  - the restored still is cas-081 after the first 3 moves of its witness; the watching still is the last step of
    cas-041's kept witness solution, compared with the solved witness state drawn directly.

  Rejected: hand-written stack lists (they could show a board no play reaches), and a fresh cas-081 still (it would
  not prove that a changed board survives the restore).

  Impact: US1 Independent Test; SC-R03G0508-001, SC-R03G0508-008.
- Q: What does a reconciling restore do with a kept solution that a strict decode would refuse? → A: The shared
  `PuzzleSave` rule: the strict decode refuses it as `r03-g05.save.badSolution`; the reconciling decode, which the
  shell uses, drops and counts it and keeps the level solved, then replays the survivors. Spires adds no case.

  Rejected: refusing the whole save for one stale solution (a player would lose every level for one kept path).

  Impact: FR-006; US3/AC4; counterexample 3.

The prompt's other categories need no new decision here: the input model, gesture timing, geometry, normals and
shading are R03-G05-04 … R03-G05-07's and stay unchanged; the level catalog is R03-G05-03's bundled 100 levels; the
fallback path is the shared store's quarantine of an unreadable save and a fresh start; D3 resource caps are
unaffected, since the save is at most 64 KiB and restore replays at most 100 × 64 actions.

## Product meaning

A player who paid once can leave Color Alchemy Spires at any moment (a call, a swipe home, the system ending the app)
and come back to the same spires, the same discs on every plinth, the same tray, the same moves left and the same
unlocked levels, without a network, an account or a prompt. Their best spire stackings are kept and can be watched
again. Nothing about them leaves the device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same spires (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, every
plinth's stack, the tray, the moves spent, the status and the unlocked levels are exactly as they were.

**Why this priority**: losing a half-built tower of glass or a solved band is the worst thing a puzzle can do to its
player.

**Independent Test**: save the game in 12 states (fresh, mid-level, after a place, after a lift, a two-high stack, out
of moves, blocked by a wrong hue, blocked by a conflict, solved, all 100 solved, aided by hint level 3, with tutorial
and clue settings changed), each built from catalog witnesses and named wrong moves, restore each into a fresh
game, and compare the state digests.

**Acceptance Scenarios**:

1. **Given** level 81 after the first 3 moves of its witness (a lift, then two places; 3 moves spent), **When** the
   game is saved and restored, **Then** the level, every stack, the tray left, the 3 moves, the status, the progress
   and the settings are equal and the digest is the same.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest (restore is pure).
3. **Given** a restored game, **When** the player undoes, **Then** nothing is undone: the undo history starts empty
   after a restore (shown to the player only through the disabled Undo), and the state is unchanged.
4. **Given** the game is reset, **Then** it equals a fresh game with the same seed and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose progress was written in the earlier form (the R03-G05-07 progress value on its own, schema 1) opens the
game after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G05-07 migrate to the current save form and keep their solved,
unaided, card and tutorial facts exactly.

**Acceptance Scenarios**:

1. **Given** a schema 1 save (a progress value alone), **When** it is opened, **Then** it becomes a current save with
   the same progress, the last opened level (or cas-001) at its start stacks, default settings and no kept solutions.
2. **Given** a save of a newer schema than the game knows, **Then** it is not opened; the shell shows its recoverable
   message with Reset, and nothing is overwritten until the player chooses Reset.
3. **Given** a damaged save (not JSON, wrong fields, a level id outside the catalog, a stack on a rock, a changed
   fixed spire, a disc kind outside the tray, more discs of a kind than the tray holds, more moves spent than the
   budget, a status that the stacks do not give), **Then** it is refused with a typed reason and the game offers
   Reset; it never crashes and never opens a half-read state.

---

### User Story 3 - Best solutions are kept and can be watched (Priority: P2)

When the player solves a level with fewer moves than before, that solution is kept; they can watch any kept solution
again, one action at a time, and see the beams turn to their targets.

**Why this priority**: a kept, checkable best result is the reason to return to a solved level.

**Independent Test**: solve levels with the catalog witnesses and with longer paths; the kept solution is the one with
fewer moves, it replays on a fresh level to a solve, and watching it changes neither the progress nor the current
play.

**Acceptance Scenarios**:

1. **Given** level 5 solved in 6 moves and later in 4, **Then** the 4-move solution is kept; a later 5-move solve keeps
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
2. **Given** all 100 witnesses played in order (each witness move a place, or a lift for kind −1, then a commit),
   **Then** every level solves within its budget and the level list reports all solved.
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

- A save whose level is solved and whose stacks solve it: restored as solved; no place, lift or commit is accepted
  (undo, redo and restart stay allowed, the play's rule).
- A save that is out of moves (failed `noMovesLeft`): restored failed; undo is empty, restart is accepted.
- A save of a blocked play (a wrong hue or a conflict): restored blocked with the same reason, still playing.
- A save whose level is locked by the progress (a hand-edited save): refused as a locked level.
- A kept solution longer than 64 actions, or with an action the level refuses: dropped on restore, counted.
- Settings outside their values (a clue choice that is not system, on or off): refused as bad settings.
- A save exactly at 64 KiB is accepted; one byte more is refused as too large before any parsing.
- The player watches a solution and the app is suspended: the save records the play they left, not the watching.
- The player is carrying a disc or has a kind armed when the app is suspended: the carry and the arm are
  presentation; the save holds the stacks before the carry, and the restored game shows no carried disc.
- The first action after a restore carries a tick below the stored last tick: refused as a stale tick (the play's
  rule); the shell's step counter continues from the stored tick, so a normal tap is never refused.
- A schema 1 save whose progress fails its own decode (for example a duplicate level): migration fails; the shell shows
  its recoverable message with Reset; the store's quarantine keeps the old file.
- Hint level 3 shown, the app ended and the game restored: the play is still aided, so its solve is not unaided.
- A saved blocked status with every move spent: refused as a status mismatch (a commit there fails `noMovesLeft`).
- A plinth stack exactly at the level's height is valid; one disc more is an invalid play.
- A stack that uses every disc of a kind is valid (tray left 0 for that kind); one more disc of it is an invalid play.
- A fixed spire stored with a different stack, or a rock stored with any disc: an invalid play.
- `hint.next` on an ended play or with the ladder at level 3: accepted; the ladder stays capped at 3 and the aided
  flag, once set, stays set until another level is opened (a restart keeps it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0508-001**: The game MUST provide a saved state (schema 2) holding: the open level id, the current play
  (every cell's stack, moves spent, last tick, status, aided flag), the progress value of R03-G05-07, the kept
  solution per solved level, and the settings (tutorial, clues); not the tray left (derived), the undo history, the
  watching position, a carried disc, an armed kind, the camera or the selection. It MUST be written as one JSON object
  with sorted keys and no time, identifier or device field.
- **FR-R03G0508-002**: Restoring MUST rebuild the play at the stored state and re-check it against the catalog level:
  one stack per cell, a rock empty, a fixed spire unchanged, a plinth 0 … heights discs of tray kinds, no kind used
  more than its count, moves spent within the budget, last tick not negative, the stored status valid for those stacks
  and moves (the status a commit there would give, or `playing`), and the level open under the progress. Any failure
  refuses the restore with a typed reason; nothing is half-restored.
- **FR-R03G0508-003**: Migration MUST bring a schema 1 save (the R03-G05-07 progress value alone) to schema 2 without
  losing a solved, unaided, card or tutorial fact; a save newer than schema 2 MUST be refused as newer (shared store
  behaviour).
- **FR-R03G0508-004**: The state digest MUST cover the level id, the play state fingerprint, the play's aided flag, the
  progress digest and the kept solutions; it MUST NOT cover the settings, the hint level shown, the watching position,
  the undo history, the dropped count, the camera, the selection, a carried disc or the quality tier. Save then
  restore MUST give the same digest.
- **FR-R03G0508-005**: A solve in normal play MUST keep the winning effective actions of that play (the accepted
  places and lifts not undone, in order, then the solving commit) when it spends fewer moves than the kept solution (a
  tie keeps the old one). Watching records nothing.
- **FR-R03G0508-006**: On restore, each kept solution MUST be checked by replaying it on a fresh play of its level (at
  most 64 actions, every action accepted, ending solved); a failing one is dropped and counted, and the level stays
  solved.
- **FR-R03G0508-007**: Watching MUST be a separate mode: start (a level with a kept solution), step (one action), stop
  (back to the play left, unchanged). Watching MUST NOT change the progress, the kept solutions or the play.
- **FR-R03G0508-008**: Every invalid request MUST be refused with a stable reason code and leave the digest unchanged:
  `r03-g05.locked` (opening a locked level), `r03-g05.no-solution` (watching without one), `r03-g05.watch-end` (a step
  past the end), `r03-g05.watching` (a play action while watching), `r03-g05.not-whole` (a value that is not a whole
  number), plus the play's own rule refusals as `r03-g05.<reason>` (for example `r03-g05.staleTick`,
  `r03-g05.trayEmpty`, `r03-g05.fixedSpire`). A save refusal carries `r03-g05.save.<case>` from the shared taxonomy. A
  solve records the level unaided only when the play is unaided.
- **FR-R03G0508-009**: All 100 levels, the solver and the witnesses MUST come from the game's bundled data; preparing,
  playing, saving, restoring and completing the game MUST need no network, store, account or permission.
- **FR-R03G0508-010**: The game's sources MUST NOT reference network, store, payment, advertising, analytics, tracking
  identifier or account interfaces; the shared automated audit MUST scan them and fail when one appears.
- **FR-R03G0508-011**: The saved state MUST be at most 64 KiB; a larger input MUST be refused before parsing. The
  largest possible save (100 levels solved with kept solutions of their full budget) MUST fit.
- **FR-R03G0508-012**: Reset MUST return the game to a fresh preparation with the same seed and clear only this
  experience's save; the shell's entitlement and other experiences' saves are untouched. Any save, restore or
  experience-core rule Color Alchemy Spires shares with an earlier round-three game MUST be a shared VisualCore piece,
  with Harmonic Helix's, Ripple Clockwork's, Prism Symphony's and Harmonic Archipelago's save bytes, digests and
  refusal codes unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards (R03-G05-07). |
| `clues` | system / on / off | system | Draw the colour-independent beam hue clues (R03-G05-07). |

Actions added by this feature (proposal): `level.open [1 … 100]`, `hint.next`, `watch.start [1 … 100]`, `watch.step`,
`watch.stop`, and the settings `settings.tutorial [0 … 1]`, `settings.clues [0 … 2]`. The play actions (place, lift,
undo, redo, restart, commit) are R03-G05-01's.

### Key Entities

- **Saved state (schema 2)**: open level id, play state, progress, kept solutions, settings.
- **Kept solution** (shared rule): level id, effective actions since the last restart (at most 14 when honest in this
  catalog: a budget of at most 13 moves plus the commit; more than 64 dropped), moves spent.
- **Restore refusal** (shared taxonomy): typed reason (damaged, too large, newer schema, unknown level, locked level,
  invalid play, status mismatch, bad settings, and bad solution in strict decode only) with a stable code.
- **Watching position** (shared): the solution's action count and the actions applied, read as "Step p of n".
- **Privacy audit** (shared, test support): the list of forbidden interfaces and the sources it scans.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0508-001**: 12 of 12 saved states of US1 restore to the same digest, on the host and on both simulator
  runtimes, and the digests of the 12 saves are equal across the three.
- **SC-R03G0508-002**: 6 of 6 schema 1 progress fixtures of R03-G05-07 migrate with every solved, unaided, card and
  tutorial fact kept.
- **SC-R03G0508-003**: Each of at least 10 malformed saves (one per refusal reason, plus the size limit) is refused with
  its typed reason; none crashes.
- **SC-R03G0508-004**: Playing the 100 stored witnesses through the game solves 100 of 100 levels, keeps 100
  solutions, and every kept solution replays to a solve.
- **SC-R03G0508-005**: The shared privacy audit scans every source of the game and finds 0 forbidden references;
  seeding one forbidden reference in a test copy makes it fail; the four earlier round-three games' audits still
  find 0.
- **SC-R03G0508-006**: The largest save (all 100 solved with full-budget solutions) is at most 64 KiB, and save plus
  restore of it takes under 1 second on the host (measured; not asserted on CI).
- **SC-R03G0508-007**: Watching a kept solution for each of 3 levels (cas-001, cas-041 with a fixed spire and
  cas-081 on a wide board) shows "Step p of n" for every step, ends solved, and leaves the game's digest equal to its
  value before watching.
- **SC-R03G0508-008**: GL stills captured from the real renderer equal their references byte for byte on both runtimes:
  a restored mid-level state of cas-081 (after the first 3 moves of its witness) equals the same state before saving,
  and the last step of watching cas-041's kept solution equals the solved witness state of cas-041; the stills of the
  two runtimes differ by at most 2/255 per channel.

## Non-functional guardrails

- Deterministic: no clock, random source, network or device state in the game; the caller passes accessibility flags.
- Bounded: restore work is at most 100 replays of at most 64 actions plus one judge per level (at most 12 beams over
  at most 16 cells); the save is ≤ 64 KiB.
- Code-only visuals: stills come from the GL renderer of R03-G05-05, never mockups.
- Shared changes (VisualCore, VisualCoreTestSupport) carry `///` docs, an API baseline update, tests and the reference
  regression in two chunks; the four earlier round-three games' tests and pinned digests are the proof that they
  changed no byte of those games.

## Replay, invalid actions, UI and limits

- **Replay strategy:** kept solutions are effective-action traces replayed on a fresh play of the catalog level; the
  current play is restored by state with re-checked invariants (its undo history is not kept).
- **Invalid action:** refused with its code; the state and digest are unchanged; the UI announces the refusal text.
- **UI:** a Watch control on a solved level with a kept solution; Step and Stop while watching; "Step p of n" as the
  watching value; Undo disabled after a restore until a new action. The shell owns Reset and the recoverable message.
- **Limits:** 100 levels; 6 … 16 cells, 1 … 12 beams and 1 … 6 disc kinds per level; budgets 5 … 13 moves; kept
  solution ≤ 64 actions; save ≤ 64 KiB; watching one level at a time.

## Counterexamples (real cases the feature must catch)

1. A save claiming cas-002 is solved with stacks under which a beam arrives with the wrong hue: refused as a status
   mismatch.
2. A save that puts a disc on a rock of cas-041, or uses one more disc of a kind than the tray holds: refused as an
   invalid play.
3. A kept solution for cas-005 that is the witness of cas-006: dropped on restore (an action is refused or the replay
   does not end solved on cas-005), the level stays solved, the dropped count is 1.

## Impossible states

- A solved status with moves spent above the budget; a play on a locked level; a kept solution for an unsolved level;
  watching a level without a kept solution; a save with a schema above 2 opened; a disc on a rock; a changed fixed
  spire; a plinth taller than the level's height; a kind used more often than its count; a blocked status naming a
  beam or a cell pair the level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the shared state store, the migration chain, the digest
builder, the R03-G05-07 progress value or any shared puzzle save, session or persistence piece instead of using them,
or if it copies Harmonic Archipelago's or Prism Symphony's save envelope, restore checks or experience-core routing
where a shared piece can carry them.

## Exit gates

Each gate is proven by a run-check attestation with exit 0 (never by a checkbox):

- Host tests of any new shared piece and of Spires' save, migration, restore, reconciliation, watching, completion and
  privacy audit (`swift test`).
- Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago unchanged after any adoption: their host
  suites with their pinned digests, and the package manifest check of the three adopting games.
- Simulator tests on iOS 27.2 and 26.5 of the Spires suites and the stills; stills compared across runtimes.
- API baseline and documentation checks; ci-local, the VisualCore host suite, the reference regression in two chunks,
  script tests, docs; the catalog check last before record.
- Device items (after ImplementationLock-100): real termination and relaunch, airplane-mode completion, on D1–D3.

## Proposed files (not yet built)

- Shared (VisualCore, plan research D1): `PuzzleExperienceCore` (VisualCoreExperience, the experience-core routing),
  `KeptSolutions.verifies` and `reconcile(_:levels:verifies:)` (VisualCoreSimulation, the kept-solution replay and
  reconciliation), `PlayRestoreCheck` and `PuzzleSaveRefusal.check(_:)` (the restore verdict), each with tests.
- Adoption: the experience cores, solutions and restore checks of Prism Symphony, Ripple Clockwork and Harmonic
  Archipelago move onto the shared pieces with their bytes, digests, codes and control lists unchanged, and their
  package manifests are rewritten; Harmonic Helix is not touched.
- `ColorAlchemySpires/Core/ColorAlchemySpiresSolutions.swift`: Spires' kept solution and trace over the shared rules.
- `ColorAlchemySpires/Core/ColorAlchemySpiresPlay.swift` (edit): a play restored at a checked state.
- `ColorAlchemySpires/Scene/ColorAlchemySpiresSave.swift`: the game type, the saved state, its canonical JSON,
  validation and the 1 → 2 step over `PuzzleSave`.
- `ColorAlchemySpires/Scene/ColorAlchemySpiresExperienceCore.swift`: the experience core (actions, digest, snapshot,
  restore, watching, outcome) over `PuzzleSession`.
- Tests: `CoreTests/ColorAlchemySpiresSolutionsTests.swift`, `CoreTests/ColorAlchemySpiresPlayRestoreTests.swift`,
  `CoreTests/ColorAlchemySpiresPrivacyAuditTests.swift`,
  `SceneTests/ColorAlchemySpiresSaveTests.swift`, `SceneTests/ColorAlchemySpiresExperienceCoreTests.swift`,
  `ExperienceTests/ColorAlchemySpiresPersistenceStillTests.swift`; fixtures `SceneTests/Fixtures/save-fixtures.json`.

## Assumptions

- The R03-G05-07 progress value (schema 1) is the earlier save form: before this feature the game had no other stored
  state, so the only migration step is 1 → 2.
- The shell saves at suspension and at safe points and owns Reset and the recoverable message (shared contract E-05).
- Entitlement is enforced by the shell before the experience opens (E-15); this feature adds nothing to it.
- A witness is played as its moves in order (a place of `kind` on `cell`, or a lift of `cell` for kind −1), then a
  commit; the catalog's budgets (5 … 13) hold every witness with 2 … 4 moves to spare.
- Lifting an earlier game's piece is acceptable only where that game's bytes, digests and codes stay the same.
