# Feature Specification: R03-G02-08 — Ripple Clockwork: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g02-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-03

**Status**: Draft

**Ledger gate**: R03-G02-08 (migration ledger, game feature of experience R03-G02) · FR-R03G0208-###,
SC-R03G0208-###, T-R03G0208-###

**Input**: the archived R03-G02-08 `/speckit-specify` prompt (round3.md line 2767) with the canonical overrides of the
invocation. Product intent: "Synchronize circular waves so particles hit target nodes at exact times." Feature
contract: "Version profiles, local save and migration; no ads, IAP, subscriptions, image-model dependency or mandatory
network." Math basis: u(t) = Σ Aᵢ sin(ωᵢ t + φᵢ) and 3D path sampling with quantized ratios and phases; solver basis:
bounded integer-frequency enumeration and adaptive swept-segment collision.

Canonical overrides:

- **Packaging (ADR-0009).** Experience R03-G02 inside the single VisualCore app: sources go to the existing Ripple
  Clockwork targets of `Packages/ExperiencesRound03`; no app target, bundle identifier, scheme or store listing. The
  app links the experience and registers it in the catalog only at its integration gate X-R03-G02.
- **Money.** The source's "no IAP" is replaced by the app's one rule: Ripple Clockwork is a premium experience,
  unlocked by the shared USD 1.99 non-consumable through the shared purchase controller (tier `premium`). The game
  itself never asks the store, never shows a price and never takes a payment; the app shell refuses to open it without
  the entitlement. No advertising, analytics identifiers, subscriptions, consumables or accounts, ever.
- **Shared pieces, reused unchanged:** the experience core contract and its conformance checks, the shared state store
  (one save per experience, atomic replace, quarantine of an unreadable save, "newer schema" refusal), the migration
  chain, the digest builder, and the shared level progress of R03-G02-07.
- **Shared pieces, lifted (owner ruling of 2026-12-03, maximal reuse).** The game-independent parts of Harmonic
  Helix's R03-G01-08 persistence become shared VisualCore pieces that both games use (proposal; the exact split is a
  plan decision): the effective-action trace and kept-solution rules (keep fewer moves, verify by replay, reconcile a
  stored list), the watching position ("Step p of n"), the strict JSON value readers of a checked decode, the JSON
  form of the guide settings, and the source privacy audit (in the shared test-support library, never in shipped
  code). Harmonic Helix adopts them with its save bytes, digests, refusal codes and every test unchanged.
- **Device-only items:** a real app termination and relaunch on D1–D3, and the airplane-mode completion check, after
  ImplementationLock-100. **Owner-only items:** none (no store, signing or account step is needed for this feature).
- **Prior completions (traceability, the last two):**
  - R03-G02-06 (pass 2026-12-03): touch and spatial interaction — the pure controller, depth picking, keyboard and
    VoiceOver commands, and the iOS input view.
  - R03-G02-07 (pass 2026-12-03): the tutorial, the shared level progress (schema 1, canonical JSON, pinned SHA-256),
    the opening rule, the level list, feedback and hints, clues and calm visuals.

## Clarifications

### Session 2026-12-03

Answered autonomously under the owner's standing delegation (safest well-supported option, existing project patterns,
the Harmonic Helix R03-G01-08 decisions where the game does not differ). Facts checked in committed code (read-only,
2026-12-03): `RippleClockworkPlay` has `init(level:)` and `apply(_:)` only (no restoring initializer and no stack
accessor); a turn, set and shift cost one move each, and undo, redo, restart and commit are free; turn, set, shift,
restart and commit push an undo snapshot; a commit judges the settings (`blocked` keeps playing, `solved` and `failed`
end); an action with a tick below the last accepted tick is refused `staleTick`; `RippleClockworkState` holds the
level fingerprint, the settings (dial steps and ratio indices), the moves spent, the last tick and the status, and is
`Codable`; the catalog's budgets are 6 … 16 and its witnesses 2 … 14 moves; the R03-G02-07 progress is the shared
`LevelProgress` with Ripple's rules (schema 1, canonical JSON, typed decode errors).

- Q: Does the save keep the undo history, or the whole action log, or only the current state? → A: only the current
  state (dial steps, ratio indices, moves spent, last tick, status), re-checked on restore; the undo history starts
  empty after a restore. Rejected: the full action log (undo, redo, restart and blocked commits are free, so it has no
  bound); the undo and redo stacks (larger saves, and each stacked state would need the same re-checks).
  Impact: FR-001, FR-002; US1/AC3.
- Q: What exactly is the save form and the digest? → A: payload schema 2, one JSON object with sorted keys `{"kept",
  "level", "play", "progress", "settings"}`: `level` the open level id; `play` `{"aided", "lastTick",
  "movesSpent", "ratioIndices", "status", "steps"}` with the status in its canonical text (R03-G02-01, clarification
  7); `progress` the
  R03-G02-07 progress object; `kept` an array sorted by level id of `{"actions", "level", "moves"}`; `settings`
  `{"clues": "system"|"on"|"off", "tutorial": true|false}`. Digest domain `"r03-g02.ripple-clockwork.v2"` over the
  level id, the play fingerprint, the aided flag (clarification 9), the progress digest and the kept solutions in
  order. Rejected: storing the rendered scene or camera (presentation, not truth), a binary form (not inspectable by
  the privacy test). Impact: FR-001, FR-004.
- Q: Is the watching position saved? → A: no. Watching is presentation over a fresh copy; a save made while watching
  records the play the player left, and a restore always opens play mode. Rejected: saving the position (a second mode
  to validate on restore for no player value). Impact: FR-001, FR-007; Edge Cases.
- Q: What is a kept solution and its bound? → A: the effective actions of the winning play since its last restart:
  the accepted turns, sets and shifts not undone, in order, then the solving commit (blocked commits and undone
  actions are dropped; ticks are renumbered 1, 2, … so the trace is tick-independent). Honest traces hold at most
  16 moves + 1 commit = 17 actions in this catalog; any trace above 64 actions (the shared bound) is dropped on
  restore. `moves` is the winning state's moves spent. Rejected: the raw record list (unbounded), the witness only
  (would lose the player's own better solutions), a Ripple-only bound of 17 (would differ from the shared rule and
  break with a future catalog). Impact: FR-005, FR-006, FR-011.
- Q: What does the privacy audit forbid and where does it look? → A: the same list as Harmonic Helix's, from the shared
  audit: it scans every Swift source of the game's Core, Scene and Experience folders (tests excluded) for the imports
  `Network`, `StoreKit`, `AdSupport`, `AppTrackingTransparency`, `CoreLocation`, `WebKit`, `CFNetwork`, `GameKit`,
  `AuthenticationServices`, and the tokens `URLSession`, `URLRequest`, `NWConnection`, `identifierForVendor`,
  `ASIdentifierManager`, `http://`, `https://`, `Date()`, `UserDefaults`; it fails on any hit and is proven by a seeded
  source string that must fail. Rejected: an app-wide audit (the shell's purchase controller legitimately uses
  StoreKit); a second copy of the list in Ripple (the owner's reuse ruling). Impact: FR-010; SC-005.
- Q: Which stored statuses are valid for given settings and moves on restore? → A: the status a commit at those
  settings and moves would give, or `playing`: `playing` is valid for any in-range settings with moves spent ≤ budget
  (the status before a commit, and after any move that follows a blocked commit); `solved` only when the judge
  solves the settings (and the level is not certified impossible); `blocked <reason>` only when moves remain (spent <
  budget) and the judge gives exactly that first reason (the missed node and tick, or the volume contact's tick,
  sub-tick and volume); `failed noMovesLeft` only when every move is spent and the judge does not solve; `failed
  impossible` only on a certified-impossible level. Statuses are stored in their canonical text (`playing`,
  `solved`, `blocked node 0 96`, `blocked volume 215 3 1`, `failed noMovesLeft`, `failed impossible`). A status the
  rule does not give, on otherwise valid values, is a status mismatch. Rejected: trusting the stored status (a
  hand-edited save could claim a solve); re-judging `playing` saves (a play before its commit has no judged status).
  Impact: FR-002; Edge Cases; counterexample 1.
- Q: What are the save refusal codes? → A: `r03-g02.save.<case>` with the same eight cases as Harmonic Helix
  (`damaged`, `tooLarge`, `unknownLevel`, `lockedLevel`, `invalidPlay`, `statusMismatch`, `badSolution`,
  `badSettings`), plus the shared chain's newer-schema refusal; the case list is one shared taxonomy and each game
  supplies its own prefix, so Helix keeps `r03-g01.save.<case>` byte for byte. Rejected: one prefix for both games
  (Helix's codes would change), free-form texts (not testable). Impact: FR-002, FR-008; SC-003.
- Q: How is a kept solution's action written? → A: as the action's own canonical JSON from R03-G02-01 (sorted keys,
  for example `{"shift":{"by":1,"selector":0,"tick":3}}` and `{"commit":{"tick":5}}`), ticks renumbered 1 … n.
  Rejected: an ad-hoc tuple form (a second encoding to keep in step with the play's own), the catalog's `[control,
  delta]` witness form (cannot express a set or a commit). Impact: FR-001, FR-005; clarification 4.
- Q: How does a restore keep the R03-G02-07 "aided" rule (hint level 3 makes the play aided until the level is left)?
  → A: the experience core owns the shared hint ladder: a `hint.next` action advances it (refused `r03-g02.watching`
  while watching), any accepted turn, set, shift, undo, redo or restart resets its level to 0, and the play's aided
  flag is saved as `play.aided` and restored; opening a level starts a new, unaided play; a solve records the level
  unaided only when the play is unaided. The aided flag is in the digest (it decides a future progress fact); the
  ladder's level shown is not (presentation, starts at 0 after a restore). Rejected: leaving hints to the shell (a
  shell-only flag is lost when the system ends the app, so hint level 3, a kill and a restore would launder an aided
  solve into an unaided one); saving the ladder level (no player value). Impact: FR-001, FR-004, FR-008; input
  schema; Edge Cases.

## Product meaning

A player who paid once can leave Ripple Clockwork at any moment (a call, a swipe home, the system ending the app) and
come back to the same clockwork, the same dial steps and ratio selectors, the same moves left and the same unlocked
levels, without a network, an account or a prompt. Their best solutions are kept and can be watched again. Nothing
about them leaves the device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same clockwork (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, the dial
steps, the ratio selectors, the moves spent, the status and the unlocked levels are exactly as they were.

**Why this priority**: losing a half-tuned clockwork or a solved band is the worst thing a puzzle can do to its player.

**Independent Test**: save the game in 12 states (fresh, mid-level, a shifted selector, out of moves, blocked by a
missed node, blocked by a touched capsule, solved, all 100 solved, with tutorial and clue settings changed), restore
each into a fresh game, and compare the state digests.

**Acceptance Scenarios**:

1. **Given** level 23 with 3 moves spent, dial 1 at step 5 and selector 1 at ratio index 2, **When** the game is
   saved and restored, **Then** the level, the steps, the ratio indices, the 3 moves, the status, the progress and the
   settings are equal and the digest is the same.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest (restore is pure).
3. **Given** a restored game, **When** the player undoes, **Then** nothing is undone: the undo history starts empty
   after a restore (stated to the player only through the disabled Undo), and the state is unchanged.
4. **Given** the game is reset, **Then** it equals a fresh game with the same seed and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose progress was written in the earlier form (the R03-G02-07 progress value on its own, schema 1) opens the
game after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G02-07 migrate to the current save form and keep their solved,
unaided, card and tutorial facts exactly.

**Acceptance Scenarios**:

1. **Given** a schema 1 save (a progress value alone), **When** it is opened, **Then** it becomes a current save with
   the same progress, the last opened level (or level 1) at its start, default settings and no stored solutions.
2. **Given** a save of a newer schema than the game knows, **Then** it is not opened; the shell shows its
   recoverable message with Reset, and nothing is overwritten until the player chooses Reset.
3. **Given** a damaged save (not JSON, wrong fields, a level id outside the catalog, a step or ratio index out of
   range, more moves spent than the budget, a status that the settings do not give), **Then** it is refused with a
   typed reason and the game offers Reset; it never crashes and never opens a half-read state.

---

### User Story 3 - Best solutions are kept and can be watched (Priority: P2)

When the player solves a level with fewer moves than before, that solution is kept; they can watch any kept solution
again, one action at a time.

**Why this priority**: a kept, checkable best result is the reason to return to a solved level.

**Independent Test**: solve levels with the catalog witnesses and with longer paths; the kept solution is the one
with fewer moves, it replays on a fresh level to a solve, and watching it changes neither the progress nor the
current play.

**Acceptance Scenarios**:

1. **Given** level 5 solved in 6 moves and later in 4, **Then** the 4-move solution is kept; a later 5-move solve
   keeps it (a tie keeps the older one).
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
2. **Given** all 100 witnesses played in order, **Then** every level solves within its budget and the level list
   reports all solved.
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

- A save whose level is solved and whose settings show a solve: restored as solved, no move can be applied.
- A save that is out of moves (failed `noMovesLeft`): restored failed; undo is empty, restart is accepted.
- A save of a blocked play (a missed node or a touched capsule): restored blocked with the same reason, still playing.
- A save whose level is locked by the progress (a hand-edited save): refused as a locked level (an opened level must
  be open).
- A kept solution longer than 64 actions, or with an action the level refuses: dropped on restore, counted.
- Settings outside their values (a clue choice that is not system, on or off): refused as bad settings.
- A save exactly at 64 KiB is accepted; one byte more is refused as too large before any parsing.
- The player watches a solution and the app is suspended: the save records the play they left, not the watching.
- The first action after a restore carries a tick below the stored last tick: refused as a stale tick (the play's
  rule); the shell's step counter continues from the stored tick, so a normal tap is never refused.
- A schema 1 save whose progress fails its own decode (for example a duplicate level): migration fails, the shell
  shows its recoverable message with Reset; the store's quarantine keeps the old file.
- Hint level 3 shown, the app ended and the game restored: the play is still aided, so its solve is not unaided.
- A saved blocked status with every move spent: refused as a status mismatch (a commit there fails `noMovesLeft`).
- A ratio index at the end of its allowed list: valid (ratios do not wrap); one past the end is an invalid play.
- `hint.next` on an ended play or with the ladder at level 3: accepted; the ladder stays capped at 3 and the aided
  flag, once set, stays set until another level is opened (a restart keeps it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G0208-001**: The game MUST provide a saved state (schema 2) holding: the open level id, the current play (dial
  steps, ratio indices, moves spent, last tick, status, aided flag), the progress value of R03-G02-07, the kept solution
  per solved level, and the settings (tutorial, clues); not the undo history and not the watching position
  (clarifications 1 and 3). It MUST be written as one JSON object with sorted keys (clarification 2) and no time,
  identifier or device field.
- **FR-R03G0208-002**: Restoring MUST rebuild the play at the stored state and re-check it against the catalog level:
  one step per dial within its range, one ratio index per selector within its allowed list, moves spent within the
  budget, last tick not negative, the stored status valid for those settings and moves under the rule of clarification
  6, and the level open under the progress. Any failure refuses the restore with a typed reason; nothing is
  half-restored.
- **FR-R03G0208-003**: Migration MUST bring a schema 1 save (the R03-G02-07 progress value alone) to schema 2 without
  losing a solved, unaided, card or tutorial fact; a save newer than schema 2 MUST be refused as newer (shared store
  behaviour).
- **FR-R03G0208-004**: The state digest MUST cover the level id, the play state fingerprint, the play's aided flag, the
  progress digest and the kept solutions; it MUST NOT cover the settings, the hint level shown, the watching position,
  the undo history, the dropped count, the camera, selection, hint level or quality tier. Save then restore MUST give
  the same digest.
- **FR-R03G0208-005**: A solve in normal play MUST keep the winning effective actions of that play (the accepted
  turns, sets and shifts not undone, in order, then the commit) when it spends fewer moves than the kept solution (a
  tie keeps the old one). Watching records nothing.
- **FR-R03G0208-006**: On restore, each kept solution MUST be checked by replaying it on a fresh play of its level (at
  most 64 actions, every action accepted, ending solved); a failing one is dropped and counted, the level stays solved.
- **FR-R03G0208-007**: Watching MUST be a separate mode: start (a level with a kept solution), step (one action), stop
  (back to the play left, unchanged). Watching MUST NOT change the progress, the kept solutions or the play.
- **FR-R03G0208-008**: Every invalid request MUST be refused with a stable reason code and leave the digest unchanged:
  `r03-g02.locked` (opening a locked level), `r03-g02.no-solution` (watching without one), `r03-g02.watch-end`
  (a step past the end), `r03-g02.watching` (a play action while watching), `r03-g02.not-whole` (a value that is not
  a whole number), plus the play's own rule refusals as `r03-g02.<reason>` (for example `r03-g02.staleTick`). A
  save refusal carries `r03-g02.save.<case>` (clarification 7). A solve records the level unaided only when the play
  is unaided (clarification 9).
- **FR-R03G0208-009**: All 100 levels, the solver and the witnesses MUST come from the game's bundled data; preparing,
  playing, saving, restoring and completing the game MUST need no network, store, account or permission.
- **FR-R03G0208-010**: The game's sources MUST NOT reference network, store, payment, advertising, analytics, tracking
  identifier or account interfaces; an automated audit, shared with Harmonic Helix, MUST fail when one appears.
- **FR-R03G0208-011**: The saved state MUST be at most 64 KiB; a larger input MUST be refused before parsing. The
  largest possible save (100 levels solved with kept solutions of their certified length) MUST fit.
- **FR-R03G0208-012**: Reset MUST return the game to a fresh preparation with the same seed and clear only this
  experience's save; the shell's entitlement and other experiences' saves are untouched. The game-independent rules
  of FR-005 … 007 and FR-010 MUST be shared VisualCore pieces used by Ripple Clockwork and Harmonic Helix, with
  Harmonic Helix's save bytes, digests and refusal codes unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show the tutorial instructions and idea cards (R03-G02-07). |
| `clues` | system / on / off | system | Draw colour-independent clues (R03-G02-07). |

Actions added by this feature (proposal): `level.open [1 … 100]`, `hint.next`, `watch.start [1 … 100]`,
`watch.step`, `watch.stop`, and the settings `settings.tutorial [0 … 1]`, `settings.clues [0 … 2]`. The play
actions (turn, set, shift, undo, redo, restart, commit) are R03-G02-01's.

### Key Entities

- **Saved state (schema 2)**: open level id, play state, progress, kept solutions, settings (clarification 2).
- **Kept solution** (shared rule): level id, effective actions since the last restart (≤ 17 when honest in this
  catalog; > 64 dropped), moves spent (clarification 4).
- **Restore refusal**: typed reason (damaged, too large, newer schema, unknown level, locked level, invalid play,
  status mismatch, bad settings, and bad solution in strict decode only) with a stable code.
- **Watching position** (shared): the solution's action count and the actions applied, read as "Step p of n".
- **Privacy audit** (shared, test support): the list of forbidden interfaces and the sources it scans.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G0208-001**: 12 of 12 saved states of US1 restore to the same digest, on the host and on both simulator
  runtimes, and the digests of the 12 saves are equal across the three.
- **SC-R03G0208-002**: 6 of 6 schema 1 progress fixtures migrate with every solved, unaided, card and tutorial fact
  kept.
- **SC-R03G0208-003**: Each of at least 10 malformed saves (one per refusal reason, plus the size limit) is refused with
  its typed reason; none crashes.
- **SC-R03G0208-004**: Playing the 100 stored witnesses through the game solves 100 of 100 levels, keeps 100
  solutions, and every kept solution replays to a solve.
- **SC-R03G0208-005**: The privacy audit scans every source of the game and finds 0 forbidden references; seeding one
  forbidden reference in a test copy makes it fail; Harmonic Helix's audit, now the shared one, still finds 0.
- **SC-R03G0208-006**: The largest save (all 100 solved with certified solutions) is at most 64 KiB, and save plus
  restore of it takes under 1 second on the host (measured; not asserted on CI).
- **SC-R03G0208-007**: Watching a kept solution for each of 3 levels (rc-001 with one dial, rc-041 with a selector and
  rc-081 with three dials) shows "Step p of n" for every step, ends solved, and leaves the digest of the game equal to
  its value before watching.
- **SC-R03G0208-008**: GL stills captured from the real renderer equal their references byte for byte on both
  runtimes: a restored mid-level state of rc-081 equals the same state before saving, and the last step of watching
  rc-041's kept solution equals the solved witness state of rc-041; the stills of the two runtimes differ by at most
  2/255 per channel.

## Non-functional guardrails

- Deterministic: no clock, random source, network or device state in the game; the caller passes accessibility flags.
- Bounded: restore work is at most 100 replays of at most 64 actions plus one judge per level; the save is ≤ 64 KiB.
- Code-only visuals: stills come from the GL renderer of R03-G02-05, never mockups.
- Shared changes (VisualCore, VisualCoreTestSupport) carry `///` docs, an API baseline update, tests and the
  reference regression in two chunks; Harmonic Helix's tests and pinned digests are the proof that they changed no
  Helix byte.

## Replay, invalid actions, UI and limits

- **Replay strategy:** kept solutions are effective-action traces replayed on a fresh play of the catalog level; the
  current play is restored by state with re-checked invariants (its undo history is not kept).
- **Invalid action:** refused with its code; the state and digest are unchanged; the UI announces the refusal text.
- **UI:** a Watch control on a solved level with a kept solution; Step and Stop while watching; "Step p of n" as the
  watching value; Undo disabled after a restore until a new action. The shell owns Reset and the recoverable message.
- **Limits:** 100 levels; kept solution ≤ 64 actions; save ≤ 64 KiB; watching one level at a time.

## Counterexamples (real cases the feature must catch)

1. A save claiming level 2 is solved with settings that do not solve it: refused as a status mismatch.
2. A save with 17 moves spent on a level whose budget is 16: refused as an invalid play.
3. A kept solution for level 5 that is the witness of level 6: dropped on restore (it does not solve level 5), the
   level stays solved, the dropped count is 1.

## Impossible states

- A solved status with moves spent above the budget; a play on a locked level; a kept solution for an unsolved level;
  watching a level without a kept solution; a save with a schema above 2 opened; a ratio index outside its list.

## Rejection as a duplicate

This feature is rejected as a duplicate if it re-implements the shared state store, the migration chain, the digest
builder or the R03-G02-07 progress value instead of using them, or if it copies Harmonic Helix's kept-solution,
watching, settings-form or privacy-audit logic instead of sharing it.

## Exit gates

Each gate is proven by a run-check attestation with exit 0 (never by a checkbox):

- Host tests of the shared pieces (VisualCore, VisualCoreTestSupport) and of Ripple's save, migration, restore,
  reconciliation, watching, completion and privacy audit (`swift test`).
- Harmonic Helix unchanged after adopting the shared pieces: its host suites and its regression on iOS 27.2 and 26.5.
- Simulator tests on iOS 27.2 and 26.5 of the Ripple suites and the stills; stills compared across runtimes.
- API baseline and documentation checks; ci-local, the VisualCore host suite, the reference regression in two chunks,
  script tests, docs.
- Device items (after ImplementationLock-100): real termination and relaunch, airplane-mode completion, on D1–D3.

## Proposed files (not yet built)

- Shared (VisualCore): the kept-solution and trace rules, the watching position, the strict JSON readers and the guide
  settings' JSON form (exact files and modules are a plan decision), with their tests.
- Shared (VisualCoreTestSupport): the source privacy audit and its test.
- `RippleClockwork/Core/RippleClockworkSolutions.swift`: Ripple's kept solution and trace over the shared rules.
- `RippleClockwork/Core/RippleClockworkPlay.swift` (edit): a play restored at a checked state.
- `RippleClockwork/Scene/RippleClockworkSave.swift`: the saved state, its canonical JSON, validation and the 1 → 2 step.
- `RippleClockwork/Scene/RippleClockworkExperienceCore.swift`: the experience core (actions, digest, snapshot, restore,
  watching, outcome).
- Harmonic Helix (edits): its solutions, save, experience core and privacy audit adopt the shared pieces.
- Tests: `CoreTests/RippleClockworkSolutionsTests.swift`, `CoreTests/RippleClockworkPrivacyAuditTests.swift`,
  `SceneTests/RippleClockworkSaveTests.swift`, `SceneTests/RippleClockworkExperienceCoreTests.swift`,
  `ExperienceTests/RippleClockworkPersistenceStillTests.swift`; fixtures `SceneTests/Fixtures/save-fixtures.json`.

## Assumptions

- The R03-G02-07 progress value (schema 1) is the earlier save form: before this feature the game had no other stored
  state, so the only migration step is 1 → 2.
- The shell saves at suspension and at safe points and owns Reset and the recoverable message (shared contract E-05).
- Entitlement is enforced by the shell before the experience opens (E-15); this feature adds nothing to it.
- Lifting a Helix piece is acceptable only where its bytes, digests and codes stay the same; where a shared form would
  change a Helix byte, the Helix-specific part stays in Helix.
