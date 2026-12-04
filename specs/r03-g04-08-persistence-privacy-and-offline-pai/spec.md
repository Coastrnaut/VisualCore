# Feature Specification: R03-G04-08 — Harmonic Archipelago: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g04-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-04

**Status**: Draft

**Ledger gate**: R03-G04-08 (migration ledger, game feature of experience R03-G04) · FR-R03G0408-###,
SC-R03G0408-###, T-R03G0408-###

**Input**: the archived R03-G04-08 `/speckit-specify` prompt (round3.md line 4897) with the canonical overrides of the
invocation. Product intent: "Tune waves across floating islands to build temporary bridges." Feature contract:
"Version profiles, local save and migration; no ads, IAP, subscriptions, image-model dependency or mandatory network."
Math basis: u(t) = Σ A_i sin(ω_i t + φ_i) with quantized frequency ratios and phases; solver basis: bounded
integer-frequency enumeration with adaptive swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G04 inside the single VisualCore app: sources go to the existing Harmonic
  Archipelago targets of `Packages/ExperiencesRound03`; no app target, bundle identifier, scheme or store listing. The
  app links the experience and registers it in the catalog only at its integration gate X-R03-G04.
- **Money.** The source's "no IAP" is replaced by the app's one rule: Harmonic Archipelago is a premium experience,
  unlocked by the shared USD 1.99 non-consumable through the shared purchase controller (tier `premium`). The game
  itself never asks the store, never shows a price and never takes a payment; the app shell refuses to open it without
  the entitlement. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Shared pieces, reused unchanged:** the experience core contract and its conformance checks, the shared state store
  (one save per experience, atomic replace, quarantine of an unreadable save, "newer schema" refusal), the migration
  chain, the digest builder, the shared level progress (here `ArchipelagoProgress` of R03-G04-07), the persistence
  pieces lifted at R03-G02-08 (`TraceableAction`, `ActionTrace`, `KeptSolution`, `KeptSolutions` with the 64-action
  bound, `SolutionWatch` with "Step p of n", `StrictJSON`, `PuzzleCodePrefix`, `PuzzleSaveRefusal`, `PuzzleRuleCode`,
  `GuideSettings.jsonObject`, `SourcePrivacyAudit` in test support) and those lifted at R03-G03-08 (`PuzzleSaveParts`
  for the size-checked schema 2 envelope, the kept list and its screening, `KeptSolutions.merge(_:into:)` and
  `PuzzleWatching`).
- **Shared pieces, lifted (owner ruling of 2026-12-03, maximal reuse).** Any part of the save, restore or experience
  core that Harmonic Archipelago would otherwise copy from Prism Symphony's R03-G03-08 files becomes a shared
  VisualCore piece (proposal; the exact split is a plan decision). Prism Symphony, Ripple Clockwork and Harmonic Helix
  adopt it with their save bytes, digests, refusal codes and every test unchanged; where a shared form would change one
  of their bytes, that part stays in the game.
- **Device-only items:** a real app termination and relaunch on D1–D3, and the airplane-mode completion check, after
  ImplementationLock-100. **Owner-only items:** none (no store, signing or account step is needed for this feature).
- **Prior completions (traceability, the last two):**
  - R03-G04-06 (pass 2026-12-04): touch and spatial interaction — a tap selects an island or a bridge and reads the
    bridge's verdict, a crown twist previews phase steps and a rock drag previews mode places, each committing one
    move on release, a 23-binding keyboard table and VoiceOver elements, a selection lift, and 40 interaction
    transcripts replayed to a pinned digest.
  - R03-G04-07 (pass 2026-12-04): the four-step tutorial and eight idea cards, `ArchipelagoProgress` (the shared level
    progress with Archipelago's rules, schema 1, canonical JSON, six pinned SHA-256 digests), the level list, status
    sentences and the three-level hint ladder, colour-independent bridge clues, spoken bridge verdicts, calm visuals
    and an aspect-aware first view.

## Clarifications

### Session 2026-12-04

Answered autonomously under the owner's standing delegation: the safest well-supported option, existing project
patterns, and Prism Symphony's R03-G03-08 decisions where the game does not differ. Facts were checked read-only in
the committed code on 2026-12-04:

- `HarmonicArchipelagoPlay` has `init(level:)`, `static func start(of:)` and `mutating func apply(_:) ->
  Result<ArchipelagoStatus, ActionRejected>` only. It has no restoring initializer, and its undo and redo stacks are
  private.
- A tune and a set cost one move each (a set to the current value too); undo, redo, restart and commit are free.
- A commit judges the settings with this precedence: `certifiedImpossible`, then solved, then `noMovesLeft` (moves
  spent ≥ budget), then `blocked` with the judgement's one reason (missed stone, else touched volume, else crossing).
- An action whose tick is below the last accepted tick is refused `staleTick`; a tune, set or commit on an ended level
  is refused `levelEnded`.
- `HarmonicArchipelagoState` holds the level fingerprint, the settings (`ArchipelagoSettings`: `modes` and `steps`,
  `Codable`), the moves spent, the last tick and the status. It is `Equatable` but not `Codable`. Its fingerprint
  covers the level fingerprint, `modes`, `steps`, the moves spent and the status's canonical text (`playing`,
  `solved`, `blocked missedStone <b> <s>`, `blocked touchedVolume <b> <v>`, `blocked crossing <f> <s>`,
  `failed noMovesLeft`, `failed impossible`) and leaves out the last tick.
- `HarmonicArchipelagoAction` is `Codable` (synthesized, for example `{"tuneMode":{"by":1,"island":0,"tick":3}}`).
- The R03-G04-07 progress is `ArchipelagoProgress` (the shared `LevelProgress` with `ArchipelagoLevelRules`: prefix
  "ha-", 100 levels, 20 per band). It has schema 1, canonical JSON, a `last` opened level and typed decode errors.
- Prism Symphony's save and experience core use the shared `PuzzleSaveParts`, `KeptSolutions`, `PuzzleWatching`,
  `SolutionWatch`, `StrictJSON`, `PuzzleSaveRefusal` and `GuideSettings.jsonObject`.

- Q: What exactly is the save form and the digest? → A: The payload is schema 2: one JSON object with sorted keys
  `{"kept", "level", "play", "progress", "settings"}`, built with the shared `PuzzleSaveParts` envelope. The fields
  are:
  - `level`: the open level id ("ha-001" … "ha-100").
  - `play`: `{"aided", "lastTick", "modes", "movesSpent", "status", "steps"}`, with the status in its canonical text.
  - `progress`: the R03-G04-07 progress object.
  - `kept`: an array sorted by level id of `{"actions", "level", "moves"}`.
  - `settings`: `{"clues": "system"|"on"|"off", "tutorial": true|false}`.

  The digest domain is `"r03-g04.harmonic-archipelago.v2"`. It covers, in order: the level id, the play fingerprint,
  the aided flag, the progress digest and the kept solutions.

  Rejected:
  - storing the scene, camera, selection or membrane tick (presentation, not truth);
  - a `Codable` dump of the state (not canonical, and it would carry the stacks);
  - one `settings` array of island pairs (it would differ from the play's own `modes`/`steps` split).

  Impact: FR-001, FR-004.
- Q: Which stored statuses are valid for the stored settings and moves on restore? → A: The status a commit at those
  settings and moves would give, or `playing`:
  - `playing` is valid for any in-range settings with moves spent ≤ budget.
  - `solved` only when the judge solves the settings and the level is not certified impossible.
  - `blocked <reason>` only when moves remain and the judge gives exactly that one reason.
  - `failed noMovesLeft` only when every move is spent and the judge does not solve.
  - `failed impossible` only on a certified-impossible level.

  Any other status on otherwise valid values is a status mismatch.

  Rejected:
  - trusting the stored status (a hand-edited save could claim a solve);
  - re-judging `playing` saves (a play before its commit has no judged status).

  Impact: FR-002; Edge Cases; counterexample 1.
- Q: Which level does a migrated schema 1 save open? → A: The progress's `last` opened level, or "ha-001" when it is
  null. The level opens at its start settings (`HarmonicArchipelagoPlay.start(of:)`), with 0 moves, tick 0,
  `playing`, not aided, the standard settings and no kept solutions. This is Prism's and Ripple's step 1 → 2.

  Rejected:
  - the highest open level (it would move a player away from the level they last chose);
  - always level 1 (it would lose the `last` fact).

  Impact: FR-003; US2/AC1.
- Q: How is a kept solution written, and what is its bound? → A: It holds the effective actions of the winning play
  since its last restart: the accepted tunes and sets not undone, in order, then the solving commit. Each action is
  the play's own synthesized JSON with sorted keys (for example `{"setPhase":{"island":1,"step":3,"tick":2}}` and
  `{"commit":{"tick":3}}`), with ticks renumbered 1 … n, kept and screened by the shared `KeptSolutions`.

  Honest traces hold at most 14 moves + 1 commit = 15 actions in this catalog. Any trace above the shared bound of 64
  actions is dropped on restore. `moves` is the winning state's moves spent.

  Rejected:
  - the raw record list (unbounded);
  - the catalog's witness settings (they would lose the player's own path);
  - an Archipelago-only bound of 15 (it would differ from the shared rule).

  Impact: FR-005, FR-006, FR-011.
- Q: Who keeps the R03-G04-07 "aided" rule across a restore? → A: The experience core owns the shared hint ladder:
  - `hint.next` advances it, and is refused `r03-g04.watching` while watching.
  - Any accepted tune, set, undo, redo or restart resets its level to 0.
  - The play's aided flag is saved as `play.aided` and restored; opening a level starts a new, unaided play.
  - A solve records the level unaided only when the play is unaided.

  The aided flag is in the digest; the ladder level shown is not.

  Rejected:
  - leaving hints to the shell (a hint level 3, a kill and a restore would launder an aided solve);
  - saving the ladder level (no player value).

  Impact: FR-001, FR-004, FR-008; Edge Cases.

The prompt's other categories need no new decision here: the input model, gesture timing, geometry, normals and
shading are R03-G04-04 … R03-G04-07's and stay unchanged; the level catalog is R03-G04-02's bundled 100 levels;
the fallback path is the shared store's quarantine of an unreadable save and a fresh start; D3 resource caps are
unaffected, since the save is at most 64 KiB and restore replays at most 100 × 64 actions.

## Product meaning

A player who paid once can leave Harmonic Archipelago at any moment (a call, a swipe home, the system ending the app)
and come back to the same islands, the same crown phases and rock modes, the same moves left and the same unlocked
levels, without a network, an account or a prompt. Their best bridge-building solutions are kept and can be watched
again. Nothing about them leaves the device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same islands (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, every
island's mode and phase, the moves spent, the status and the unlocked levels are exactly as they were.

**Why this priority**: losing a half-tuned archipelago or a solved band is the worst thing a puzzle can do to its
player.

**Independent Test**: save the game in 12 states (fresh, mid-level, a tuned phase, a set mode, out of moves, blocked by
a missed stone, blocked by a touched storm, blocked by a crossing, solved, all 100 solved, aided by hint level 3, with
tutorial and clue settings changed), restore each into a fresh game, and compare the state digests.

**Acceptance Scenarios**:

1. **Given** level 23 with 3 moves spent and its islands at modes [1, 0, …] and phases [2, 0, …], **When** the game is
   saved and restored, **Then** the level, every mode and phase, the 3 moves, the status, the progress and the
   settings are equal and the digest is the same.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest (restore is pure).
3. **Given** a restored game, **When** the player undoes, **Then** nothing is undone: the undo history starts empty
   after a restore (shown to the player only through the disabled Undo), and the state is unchanged.
4. **Given** the game is reset, **Then** it equals a fresh game with the same seed and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose progress was written in the earlier form (the R03-G04-07 progress value on its own, schema 1) opens the
game after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G04-07 migrate to the current save form and keep their solved,
unaided, card and tutorial facts exactly.

**Acceptance Scenarios**:

1. **Given** a schema 1 save (a progress value alone), **When** it is opened, **Then** it becomes a current save with
   the same progress, the last opened level (or ha-001) at its start settings, default settings and no kept solutions.
2. **Given** a save of a newer schema than the game knows, **Then** it is not opened; the shell shows its recoverable
   message with Reset, and nothing is overwritten until the player chooses Reset.
3. **Given** a damaged save (not JSON, wrong fields, a level id outside the catalog, a mode index or phase step out of
   range, a fixed control not at 0, more moves spent than the budget, a status that the settings do not give),
   **Then** it is refused with a typed reason and the game offers Reset; it never crashes and never opens a half-read
   state.

---

### User Story 3 - Best solutions are kept and can be watched (Priority: P2)

When the player solves a level with fewer moves than before, that solution is kept; they can watch any kept solution
again, one action at a time, and see the membranes take hold.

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
2. **Given** all 100 witnesses played in order (one set per control whose target differs from its start, then a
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

- A save whose level is solved and whose settings solve it: restored as solved; no tune, set or commit is accepted
  (undo, redo and restart stay allowed, the play's rule).
- A save that is out of moves (failed `noMovesLeft`): restored failed; undo is empty, restart is accepted.
- A save of a blocked play (a missed stone, a touched storm or a crossing): restored blocked with the same reason,
  still playing.
- A save whose level is locked by the progress (a hand-edited save): refused as a locked level.
- A kept solution longer than 64 actions, or with an action the level refuses: dropped on restore, counted.
- Settings outside their values (a clue choice that is not system, on or off): refused as bad settings.
- A save exactly at 64 KiB is accepted; one byte more is refused as too large before any parsing.
- The player watches a solution and the app is suspended: the save records the play they left, not the watching.
- The first action after a restore carries a tick below the stored last tick: refused as a stale tick (the play's
  rule); the shell's step counter continues from the stored tick, so a normal tap is never refused.
- A schema 1 save whose progress fails its own decode (for example a duplicate level): migration fails; the shell shows
  its recoverable message with Reset; the store's quarantine keeps the old file.
- Hint level 3 shown, the app ended and the game restored: the play is still aided, so its solve is not unaided.
- A saved blocked status with every move spent: refused as a status mismatch (a commit there fails `noMovesLeft`).
- A mode index at the last place of an island's allowed list, or a phase step at the last step of its ring: valid; one
  past the end is an invalid play (tunes wrap in play, but a stored index never wraps).
- A fixed control (an island with one mode, or a ring of one step) stored at anything but 0: an invalid play.
- A drifting level saved at a blocked status: the stored reason must be the judge's first reason over all 7 membrane
  ticks; the membrane tick shown at save time is presentation and is not stored.
- `hint.next` on an ended play or with the ladder at level 3: accepted; the ladder stays capped at 3 and the aided
  flag, once set, stays set until another level is opened (a restart keeps it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0408-001**: The game MUST provide a saved state (schema 2) holding: the open level id, the current play
  (mode indices, phase steps, moves spent, last tick, status, aided flag), the progress value of R03-G04-07, the kept
  solution per solved level, and the settings (tutorial, clues); not the undo history, the watching position, the
  membrane tick, the camera or the selection. It MUST be written as one JSON object with sorted keys and no time,
  identifier or device field.
- **FR-R03G0408-002**: Restoring MUST rebuild the play at the stored state and re-check it against the catalog level:
  one mode index and one phase step per island, each within its island's allowed list and ring (0 for a fixed
  control), moves spent within the budget, last tick not negative, the stored status valid for those settings and
  moves (the status a commit there would give, or `playing`), and the level open under the progress. Any failure
  refuses the restore with a typed reason; nothing is half-restored.
- **FR-R03G0408-003**: Migration MUST bring a schema 1 save (the R03-G04-07 progress value alone) to schema 2 without
  losing a solved, unaided, card or tutorial fact; a save newer than schema 2 MUST be refused as newer (shared store
  behaviour).
- **FR-R03G0408-004**: The state digest MUST cover the level id, the play state fingerprint, the play's aided flag, the
  progress digest and the kept solutions; it MUST NOT cover the settings, the hint level shown, the watching position,
  the undo history, the dropped count, the camera, the selection, the membrane tick or the quality tier. Save then
  restore MUST give the same digest.
- **FR-R03G0408-005**: A solve in normal play MUST keep the winning effective actions of that play (the accepted tunes
  and sets not undone, in order, then the solving commit) when it spends fewer moves than the kept solution (a tie
  keeps the old one). Watching records nothing.
- **FR-R03G0408-006**: On restore, each kept solution MUST be checked by replaying it on a fresh play of its level (at
  most 64 actions, every action accepted, ending solved); a failing one is dropped and counted, and the level stays
  solved.
- **FR-R03G0408-007**: Watching MUST be a separate mode: start (a level with a kept solution), step (one action), stop
  (back to the play left, unchanged). Watching MUST NOT change the progress, the kept solutions or the play.
- **FR-R03G0408-008**: Every invalid request MUST be refused with a stable reason code and leave the digest unchanged:
  `r03-g04.locked` (opening a locked level), `r03-g04.no-solution` (watching without one), `r03-g04.watch-end` (a step
  past the end), `r03-g04.watching` (a play action while watching), `r03-g04.not-whole` (a value that is not a whole
  number), plus the play's own rule refusals as `r03-g04.<reason>` (for example `r03-g04.staleTick`,
  `r03-g04.fixedIsland`). A save refusal carries `r03-g04.save.<case>` from the shared taxonomy. A solve records the
  level unaided only when the play is unaided.
- **FR-R03G0408-009**: All 100 levels, the solver and the witnesses MUST come from the game's bundled data; preparing,
  playing, saving, restoring and completing the game MUST need no network, store, account or permission.
- **FR-R03G0408-010**: The game's sources MUST NOT reference network, store, payment, advertising, analytics, tracking
  identifier or account interfaces; the shared automated audit MUST scan them and fail when one appears.
- **FR-R03G0408-011**: The saved state MUST be at most 64 KiB; a larger input MUST be refused before parsing. The
  largest possible save (100 levels solved with kept solutions of their full budget) MUST fit.
- **FR-R03G0408-012**: Reset MUST return the game to a fresh preparation with the same seed and clear only this
  experience's save; the shell's entitlement and other experiences' saves are untouched. Any save, restore or
  experience-core rule Harmonic Archipelago shares with Prism Symphony MUST be a shared VisualCore piece, with Prism
  Symphony's, Ripple Clockwork's and Harmonic Helix's save bytes, digests and refusal codes unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards (R03-G04-07). |
| `clues` | system / on / off | system | Draw the colour-independent bridge clues (R03-G04-07). |

Actions added by this feature (proposal): `level.open [1 … 100]`, `hint.next`, `watch.start [1 … 100]`, `watch.step`,
`watch.stop`, and the settings `settings.tutorial [0 … 1]`, `settings.clues [0 … 2]`. The play actions (mode and phase
tunes and sets, undo, redo, restart, commit) are R03-G04-01's.

### Key Entities

- **Saved state (schema 2)**: open level id, play state, progress, kept solutions, settings.
- **Kept solution** (shared rule): level id, effective actions since the last restart (at most 15 when honest in this
  catalog: a budget of at most 14 moves plus the commit; more than 64 dropped), moves spent.
- **Restore refusal** (shared taxonomy): typed reason (damaged, too large, newer schema, unknown level, locked level,
  invalid play, status mismatch, bad settings, and bad solution in strict decode only) with a stable code.
- **Watching position** (shared): the solution's action count and the actions applied, read as "Step p of n".
- **Privacy audit** (shared, test support): the list of forbidden interfaces and the sources it scans.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0408-001**: 12 of 12 saved states of US1 restore to the same digest, on the host and on both simulator
  runtimes, and the digests of the 12 saves are equal across the three.
- **SC-R03G0408-002**: 6 of 6 schema 1 progress fixtures of R03-G04-07 migrate with every solved, unaided, card and
  tutorial fact kept.
- **SC-R03G0408-003**: Each of at least 10 malformed saves (one per refusal reason, plus the size limit) is refused with
  its typed reason; none crashes.
- **SC-R03G0408-004**: Playing the 100 stored witnesses through the game solves 100 of 100 levels, keeps 100
  solutions, and every kept solution replays to a solve.
- **SC-R03G0408-005**: The shared privacy audit scans every source of the game and finds 0 forbidden references;
  seeding one forbidden reference in a test copy makes it fail; Prism Symphony's, Ripple Clockwork's and Harmonic
  Helix's audits still find 0.
- **SC-R03G0408-006**: The largest save (all 100 solved with full-budget solutions) is at most 64 KiB, and save plus
  restore of it takes under 1 second on the host (measured; not asserted on CI).
- **SC-R03G0408-007**: Watching a kept solution for each of 3 levels (ha-001, ha-041 with three bridges and a clearance,
  and ha-081 with drift) shows "Step p of n" for every step, ends solved, and leaves the game's digest equal to its
  value before watching.
- **SC-R03G0408-008**: GL stills captured from the real renderer equal their references byte for byte on both runtimes:
  a restored mid-level state of ha-081 equals the same state before saving, and the last step of watching ha-041's
  kept solution equals the solved witness state of ha-041; the stills of the two runtimes differ by at most 2/255 per
  channel.

## Non-functional guardrails

- Deterministic: no clock, random source, network or device state in the game; the caller passes accessibility flags.
- Bounded: restore work is at most 100 replays of at most 64 actions plus one judge per level (7 membrane ticks per
  bridge); the save is ≤ 64 KiB.
- Code-only visuals: stills come from the GL renderer of R03-G04-05, never mockups.
- Shared changes (VisualCore, VisualCoreTestSupport) carry `///` docs, an API baseline update, tests and the reference
  regression in two chunks; Prism Symphony's, Ripple Clockwork's and Harmonic Helix's tests and pinned digests are the
  proof that they changed no byte of those games.

## Replay, invalid actions, UI and limits

- **Replay strategy:** kept solutions are effective-action traces replayed on a fresh play of the catalog level; the
  current play is restored by state with re-checked invariants (its undo history is not kept).
- **Invalid action:** refused with its code; the state and digest are unchanged; the UI announces the refusal text.
- **UI:** a Watch control on a solved level with a kept solution; Step and Stop while watching; "Step p of n" as the
  watching value; Undo disabled after a restore until a new action. The shell owns Reset and the recoverable message.
- **Limits:** 100 levels; 2 … 6 islands and 1 … 5 bridges per level; budgets 5 … 14 moves; kept solution ≤ 64 actions;
  save ≤ 64 KiB; watching one level at a time.

## Counterexamples (real cases the feature must catch)

1. A save claiming ha-002 is solved with settings that do not hold every bridge: refused as a status mismatch.
2. A save with 15 moves spent on a level whose budget is 14: refused as an invalid play.
3. A kept solution for ha-005 that is the witness of ha-006: dropped on restore (an action is refused or the replay
   does not end solved on ha-005), the level stays solved, the dropped count is 1.

## Impossible states

- A solved status with moves spent above the budget; a play on a locked level; a kept solution for an unsolved level;
  watching a level without a kept solution; a save with a schema above 2 opened; a mode index or phase step outside
  its island's list or ring; a fixed control at anything but 0; a blocked status naming a bridge, stone or volume the
  level does not have.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the shared state store, the migration chain, the digest
builder, the R03-G04-07 progress value or any R03-G02-08 or R03-G03-08 shared persistence piece instead of using them,
or if it copies Prism Symphony's or Ripple Clockwork's save envelope, restore checks or experience-core routing where a
shared piece can carry them.

## Exit gates

Each gate is proven by a run-check attestation with exit 0 (never by a checkbox):

- Host tests of any new shared piece and of Archipelago's save, migration, restore, reconciliation, watching,
  completion and privacy audit (`swift test`).
- Prism Symphony, Ripple Clockwork and Harmonic Helix unchanged after any adoption: their host suites with their pinned
  digests.
- Simulator tests on iOS 27.2 and 26.5 of the Archipelago suites and the stills; stills compared across runtimes.
- API baseline and documentation checks; ci-local, the VisualCore host suite, the reference regression in two chunks,
  script tests, docs; the catalog check last before record.
- Device items (after ImplementationLock-100): real termination and relaunch, airplane-mode completion, on D1–D3.

## Proposed files (not yet built)

- Shared (VisualCore, plan research D1): additions to `VisualCoreExperience/PuzzleSaveParts.swift` (the progress
  object, the checked progress value, the kept entry's structural check) and the new
  `VisualCoreExperience/PuzzleCoreParts.swift` (whole numbers, rule refusal, outcome codes, the shared control tail,
  the guide-setting update), with `VisualCoreExperienceTests/PuzzleCorePartsTests.swift`. Prism Symphony's and Ripple
  Clockwork's save and experience core (edits) adopt them all; Harmonic Helix's (edits) adopt those whose behaviour is
  identical.
- `HarmonicArchipelago/Core/HarmonicArchipelagoSolutions.swift`: Archipelago's kept solution and trace over the shared
  rules.
- `HarmonicArchipelago/Core/HarmonicArchipelagoPlay.swift` (edit): a play restored at a checked state.
- `HarmonicArchipelago/Scene/HarmonicArchipelagoSave.swift`: the saved state, its canonical JSON, validation and the
  1 → 2 step.
- `HarmonicArchipelago/Scene/HarmonicArchipelagoExperienceCore.swift`: the experience core (actions, digest, snapshot,
  restore, watching, outcome).
- Tests: `CoreTests/HarmonicArchipelagoSolutionsTests.swift`, `CoreTests/HarmonicArchipelagoPrivacyAuditTests.swift`,
  `SceneTests/HarmonicArchipelagoSaveTests.swift`, `SceneTests/HarmonicArchipelagoExperienceCoreTests.swift`,
  `ExperienceTests/HarmonicArchipelagoPersistenceStillTests.swift`; fixtures `SceneTests/Fixtures/save-fixtures.json`.

## Assumptions

- The R03-G04-07 progress value (schema 1) is the earlier save form: before this feature the game had no other stored
  state, so the only migration step is 1 → 2.
- The shell saves at suspension and at safe points and owns Reset and the recoverable message (shared contract E-05).
- Entitlement is enforced by the shell before the experience opens (E-15); this feature adds nothing to it.
- A witness is played as one set per control (mode or phase) whose target differs from its start, then a commit; the
  catalog's budgets (5 … 14) hold every witness.
- Lifting a Prism piece is acceptable only where Prism's, Ripple's and Helix's bytes, digests and codes stay the same.
