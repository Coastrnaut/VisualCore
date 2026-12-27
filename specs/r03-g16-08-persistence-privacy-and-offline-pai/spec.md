# Feature Specification: R03-G16-08 — Color Vaults: Persistence, privacy and offline paid completion

**Feature Branch**: `r03-g16-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Clarified 2026-12-26

**Ledger gate**: R03-G16-08 (migration ledger, game feature of experience R03-G16) · FR-R03G1608-###,
SC-R03G1608-###, T-R03G1608-###

**Input**: the archived R03-G16-08 `/speckit-specify` prompt with the canonical overrides of the invocation.
- Product intent: "Route light through nested chambers with subtractive filter gates."
- Feature contract: "Version profiles, local save and migration; no ads, IAP, subscriptions, image-model dependency or
  mandatory network."
- Math basis: discrete hue index h in Z_12; edge transfer h_next = (h + δ) mod 12; secondary glyph code.
- Solver basis: constraint propagation and backtracking with a uniqueness proof (R03-G16-02).

**Source provenance**: the archived prompt (`docs/archive/planning/rounds/round3.md:17677`); the R03-G16 entry of
`docs/catalog/experience-catalog.json`; the committed Color Vaults targets of
`Packages/ExperiencesRound03/ColorVaults`; the recorded models R03-G08-08 (Phase Prism) and R03-G09-08 (Polar
Waveglass); the shared code of `Packages/VisualCore`, read on 2026-12-26. Everything this document says will be added is
a proposal. Numbers marked "drafting figure" come from a stand-alone Python model over the stored curriculum; they are
not evidence, and the tests measure them again.

Canonical overrides:

- **Packaging (ADR-0009).** The sources go to the existing Color Vaults targets of `Packages/ExperiencesRound03`. No app
  target, bundle identifier, scheme or store listing is added. The app links and registers the experience only at
  X-R03-G16.
- **Money.** The source's "no IAP" is replaced by the app's one rule. Color Vaults is a premium experience (tier
  `premium` in the catalog), unlocked by the shared USD 1.99 non-consumable. The entitlement comes from the app's shared
  purchase controller only. The game holds no purchase code, shows no price and never asks the store; the app shell
  refuses to open it without the entitlement. No advertising, tracking, analytics, subscription, consumable or account.
- **Version profiles.** Read as the schema version of the save. The app has no player profiles; a game has one save.
- **Evidence.** Host tests and one iOS 27.2 simulator pass, run from a `git archive` export outside the documents
  folder. iOS 26.5 runs only at X-R03-G16. Tests are short; there is no soak or endurance run. No physical device is
  used before ImplementationLock-100.
- **Device-only items:** a real termination and relaunch, and completion in airplane mode, on D1 → D2 → D3.
  **Owner-only items:** none.
- **Prior completions (traceability, the last two):**
  - R03-G16-06 (pass, record commit `f696a363d`): sweep, tap, keys, accessibility elements, readings, highlight and
    camera. Its selection, pending turn and camera are never stored (its FR-R03G1606-006).
  - R03-G16-07 (pass, record commit `0115aa5f6`): the four-step tutorial, eight idea cards, `VaultProgress` (schema 1,
    six pinned digests), the hint ladder, the status sentences and the colour-independent marks. Its hand-over to this
    gate is: storing the progress.

## Clarifications

### Session 2026-12-26

Resolved by the lead under the owner's standing delegation.

- Q: How are the tutorial step and the seen cards stored? → A: Through two shared, opt-in controls, `guide.card` and
  `guide.step`, in the shared session. Color Vaults declares them; the nine integrated games keep their control lists,
  bytes and digests in this gate. Rejected: all nine adopting it here (their pinned control lists and presenters change,
  which is a repair of its own); leaving it to R03-G16-10 (the save would hold fields that nothing fills). The nine
  games do lose both facts on relaunch today; that fault is handed to R03-G16-10, whose presenter is the first to send
  the records, and it must be repaired in all nine before X-R03-G16. Harmonic Helix has its own core and needs its own
  edit.
- Q: Is the optional last tick lifted? → A: Yes. The check and the JSON reading and writing become shared pieces, and
  Polar Waveglass adopts them with unchanged bytes and digests. Rejected: writing them again in Color Vaults, the
  second copy that the reuse rule forbids.
- Q: What happens in the app when a kept solution no longer replays? → A: The engine's rule stays: it refuses the save
  as `snapshot.state-mismatch`. The drop is promised for the core alone; one test proves the core's drop and one the
  engine's refusal. In the app the case needs a changed bundled catalog; the test builds the bad session directly.
  Rejected: a reconciled restore in the engine (it changes every experience; it needs a gate of its own before any
  shipped catalog changes); kept solutions outside the digest (it changes the pins of nine games).
- Q: How is a stored outcome read? → A: By an exact parser of the canonical text. Unknown text is `invalidPlay`; a
  well-formed text that the commit does not give is `statusMismatch`. Rejected: comparing texts only, which would give
  every wrong text the second reason, unlike all earlier games.
- Q: Which stills prove the restore? → A: cv-081 after 3 turns and cv-041 solved, 390 × 844 px, authored first view,
  tier 0, beat 0, marks off, no celebration. Rejected: 1,024 × 1,024 px, which is not a phone's view and adds nothing to
  a byte comparison.

## Shared pieces

### Adopted unchanged

Each was opened on 2026-12-26. VC stands for `Packages/VisualCore/Sources`. What the table names is used as it is. Five
of the files also gain an addition: `PlayRestoreCheck.swift` and `PuzzleSaveParts.swift` by L1; `PuzzleSession.swift`,
`PuzzleCoreParts.swift` and `PuzzleExperienceCore.swift` by L2.

| Piece | Place | Used for |
|---|---|---|
| `PuzzleGame`, `PuzzleSave` | `VC/VisualCoreExperience/PuzzleSave.swift:31`, `:101` | save form, checks |
| `PuzzleSave.migrateOneToTwo` | `VC/VisualCoreExperience/PuzzleSave.swift:227` | schema 1 → 2 |
| `PuzzleCodePrefix`, `PuzzleSaveRefusal`, `PuzzleRuleCode` | `VC/VisualCoreExperience/PuzzleSaveForm.swift:22`, `:30`, `:88` | codes |
| `PuzzleSaveParts` with `integers` | `VC/VisualCoreExperience/PuzzleSaveParts.swift:41`, `:162` | JSON parts, kept screening |
| `PuzzleMoveResult`, `PuzzleSessionGame`, `PuzzleSession` | `VC/VisualCoreExperience/PuzzleSession.swift:32`, `:72`, `:86` | routing, digest |
| `PuzzleExperienceCore` | `VC/VisualCoreExperience/PuzzleExperienceCore.swift:34` | the experience core's defaults |
| `PuzzleCoreParts.tailControls` | `VC/VisualCoreExperience/PuzzleCoreParts.swift:63` | the 11 common controls |
| `GuideSettings` with `jsonObject` | `VC/VisualCoreExperience/GuideComfort.swift:20`, `PuzzleSaveForm.swift:129` | the two settings |
| `SavedStateStore` | `VC/VisualCoreExperience/SavedStateStore.swift:52` | atomic write, quarantine (shell) |
| `ExperienceConformance.run` | `VC/VisualCoreExperience/ExperienceConformance.swift:101` | contract check in tests |
| `MigrationChain`, `StrictJSON` | `VC/VisualCorePersistence/Migration.swift:6`, `StrictJSON.swift:24` | versions, strict reading |
| `TraceableAction` with `commitEntersHistory` | `VC/VisualCoreSimulation/KeptSolutions.swift:41`, `:51` | action roles |
| `KeptSolution`, `ActionTrace`, `KeptSolutions`, `SolutionWatch` | `VC/VisualCoreSimulation/KeptSolutions.swift:63`, `:85`, `:136`, `:173` | best solutions, "Step p of n" |
| `PuzzleWatching` | `VC/VisualCoreSimulation/PuzzleWatching.swift:14` | watching mode |
| `PlayRestoreCheck` with `status` | `VC/VisualCoreSimulation/PlayRestoreCheck.swift:12`, `:48` | restore verdict |
| `LevelProgress`, `HintLadder` | `VC/VisualCoreSimulation/LevelProgression.swift:110`, `:445` | progress, aided plays |
| `BundledCatalogCache` | `VC/VisualCoreSimulation/BundledCatalogCache.swift:17` | one catalog load per process |
| `RingTurns.holds` | `VC/VisualCoreMath/RingTurns.swift:138` | "can these moves reach this setting" |
| `SourcePrivacyAudit` (test support) | `VC/VisualCoreTestSupport/SourcePrivacyAudit.swift:14` | privacy audit |
| `CoreDriver` with `witnessRun` (test support) | `VC/VisualCoreTestSupport/CoreDriver.swift:73`, `CoreDriverWitness.swift:54` | playing 100 levels |
| `PuzzleSaveAlteration` (test support) | `VC/VisualCoreTestSupport/PuzzleSaveAlteration.swift:21` | damaged saves |

`Packages/VisualCoreRendering` holds no save code. This feature uses only its `StillProbe`
(`VisualCoreRendering/StillProbe.swift:23`) in the still tests. The purchase controller
(`VisualCoreStore/PurchaseController.swift:14`) is read by the app shell, never by this game.

### Lifts of this gate

- **L1, the optional last tick.** Polar Waveglass checks privately that a last tick may be absent only before the first
  action and is otherwise high enough for its moves (`PolarWaveglass/Core/PolarWaveglassPlay.swift:441-448`), and it
  writes and reads the JSON `null` privately (`PolarWaveglass/Scene/PolarWaveglassSave.swift:132`, `:155-162`). Color
  Vaults has the same optional tick (`ColorVaults/Core/ColorVaultsPlay.swift:162`) and needs both rules. Callers: Polar
  Waveglass and Color Vaults. R03-G09-08 left it private because only one game had it; that reason ends here.
- **L2, recording the tutorial step and seen cards.** No game does this today (see "What the code does today"). The
  piece belongs to the shared session from the start. First caller: Color Vaults. Later callers: the nine integrated
  round-three games (R03-G16-10).
- **Not a lift:** the catalog cache wrapper, the action-role switch, the play object's keys and the outcome text. They
  name only this game's types, as ruled in R03-G08-08 and R03-G09-08.

### Lessons taken from the two model gates

- **A failed check enters no history.** Found late in R03-G08-08: with the wrong setting an undo after a failed check
  loses the kept solution. A Color Vaults commit records nothing (`ColorVaultsPlay.swift:236`), so the trace is told so
  from the start.
- **The moves rule has a parity.** A bound alone accepts plays that nobody can play. The shared rule is used at once.
- **The largest save is measured.** Both models first estimated it and corrected the arithmetic afterwards. Here the
  figure is a drafting figure until the test prints the bytes.
- **A test double is not an engine run.** Both models state that a bad kept solution is dropped on restore. That is true
  of the core, but not through the app's engine (see below). This spec says which layer each promise is about.
- **Stale package manifests.** An edit in a packaged game (Polar Waveglass, for L1) rewrites that game's package
  manifest in the same commit.
- **Persistence products.** `ColorVaultsScene` and `ColorVaultsSceneTests` do not link `VisualCorePersistence` yet
  (`Packages/ExperiencesRound03/Package.swift`, the two targets of these names); this gate adds it. The core target and
  its tests already link what they need.

## What the code does today

Facts read in the committed code on 2026-12-26.

- **The play cannot be restored.** `ColorVaultsPlay` has `init(level:)` (`:172`) and `apply` (`:207`) only. Its undo and
  redo lists are private (`:166`). It has no state type and no parser for its outcome text. Line numbers in this list
  belong to `ColorVaults/Core/ColorVaultsPlay.swift` unless another file is named.
- **Turns.** A turn moves one gate's shift by ±1 on a ring of 12, wrapping, and costs one move. Pinned gates and the
  outer vault never turn. Undo, redo, restart and commit are free. A restart is itself an undoable step (`:233-235`).
- **Order of refusals:** `levelEnded`, `staleTick`, `unknownGate`, `badDirection`, `pinnedGate`, `budgetExhausted`; then
  `nothingToUndo` or `nothingToRedo` (`:208-236`).
- **Outcomes and their texts** (`:139`): `open`, `solved`, `impossible`, and `failedCommit:unmatched:` followed by the
  astray rooms, the leaking rooms and the clashing walls, for example `failedCommit:unmatched:2,3,4,6:5:`. One or
  two of the lists may be empty, never all three.
- **The fingerprint** covers the level, every shift, the moves and the outcome. It leaves out the last tick (`:191`).
- **Distance.** `ColorVaultsReplay.turnCount(from:to:)` (`ColorVaults/Core/ColorVaultsReplay.swift:151`) already gives
  the fewest turns between two settings. It is internal to the core target, which is where the restore check goes.
- **The tutorial step and the seen cards are never stored.** `LevelProgress.markCardSeen(_:)` and `setTutorialStep(_:)`
  exist (`LevelProgression.swift:225`, `:243`), but no shipped source calls them, only tests. The nine integrated games
  keep both facts in the presenter (`GuideTutorialState.swift:29-30`: "hidden until the presenter is made again"). So
  after a relaunch their idea cards show again and the tutorial starts over. FR-R03G1607-002 requires that Color Vaults
  records the cards seen.
- **The engine compares digests.** At the current schema, `ExperienceEngine.restore` refuses a snapshot whose restored
  digest differs from the stored one (`VC/VisualCoreExperience/ExperienceEngine.swift:367-370`, code
  `snapshot.state-mismatch`). The digest covers the kept solutions. A core that drops one on restore therefore has
  another digest, and the engine refuses the whole save.

**The catalog (drafting figures, counted from the stored curriculum).** 100 levels `cv-001` … `cv-100`; 2 … 12 chambers;
180 turnable gates in all, 1 … 3 per level; 80 levels have pinned gates; budgets 6 … 18, 1,071 in all; witnesses of 2 …
16 turns, 751 in all; 2, 3 or 4 moves to spare; no certified-impossible level. The Python model repeats all 100
witnesses and all 100 stored contrast judgements without a difference.

## Design decisions of this draft

- **Save form.** Payload schema 2, one JSON object with sorted keys `{"kept", "level", "play", "progress",
  "settings"}` through the shared envelope:

  | Field | Content |
  |---|---|
  | `level` | the open level id |
  | `play` | `{"aided", "lastTick", "moves", "outcome", "shifts"}` |
  | `progress` | the R03-G16-07 progress object, unchanged |
  | `kept` | `[{"actions", "level", "moves"}]`, sorted by level id |
  | `settings` | `{"clues": "system"/"on"/"off", "tutorial": true/false}` |

  `shifts` has one integer per chamber in stored order, the outer vault's 0 included. `lastTick` is an integer, or
  `null` before the first accepted action. `outcome` is the play's canonical text. Rejected: storing only the turnable
  gates' shifts (shorter, but a moved pinned gate could then not be seen or refused).
- **Valid setting.** One shift per chamber, each 0 … 11 (a stored 12 or −1 is refused, never reduced); the outer vault
  at 0; every pinned gate at its start. Every such setting can be reached.
- **Valid moves.** With d the fewest turns from the start: 0 ≤ moves ≤ budget, moves ≥ d, and moves − d even. All rings
  have 12 places, so no odd way round exists. A drafting check of this rule against every walk on all 100 levels
  (616,500 pairs of setting and moves) found no difference.
- **Valid last tick.** Absent only with 0 moves and `open`. Otherwise at least 0, at least moves − 1 for `open`, and at
  least moves for any other outcome, since the commit came after the turns and every action has its own tick.
- **Valid outcome.** `open`, or exactly what a commit gives at that setting.
- **Migration.** Schema 1 is the R03-G16-07 progress value alone. It opens the progress's last level, or cv-001, at its
  start, with default settings, no kept solutions and an unaided play.
- **Kept solution.** The accepted turns since the last restart that were not undone, then the solving commit, with ticks
  1 … n. At most 18 turns and a commit in this catalog; the level format's budget of 60 also stays inside the shared
  limit of 64 actions.
- **Save size.** The shared limit of 65,536 bytes is kept. Drafting figures: the kept solutions of all 100 levels, each
  spending its full budget on its highest turnable gate, take 57,038 bytes; the whole save 59,234 bytes. This is an
  upper bound, 6,302 bytes below the limit; the largest save that honest play can reach is 57,042 bytes (planning
  model).
- **Controls.** One game control, `vault.turn [gate 1 … 11, direction −1 … 1]`, then the shared 11 and the two guide
  records, 14 in all. The play itself refuses a gate the level lacks, a pinned gate and direction 0.
- **Codes and digest.** Code prefix `r03-g16`; digest domain `r03-g16.color-vaults.v2`. The older core codes keep their
  form `r3-g16.…`, as in Polar Waveglass.
- **Quality tier.** Four tiers, as in the look table of R03-G16-05; not saved and not in the digest.

## Product meaning

A player who paid once can leave Color Vaults at any moment and come back to the same vault: every gate at the same hue
shift, the same moves left, the same levels open. The tutorial does not start over and a card once read stays read. The
best solutions are kept and can be watched again, one turn at a time, as the light finds its way inwards. All of it
works without a network, and nothing about the player leaves the device.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Come back to the same vault (Priority: P1)

The player is part-way through a level, leaves the app, and the system ends it. On the next launch the level, every
gate, the moves spent, the outcome and the open levels are exactly as they were.

**Why this priority**: losing a half-solved vault or a solved band is the worst thing a puzzle can do to its player.

**Independent Test**: build 14 states by playing, never by writing a setting by hand; save, restore into a fresh game
and compare digests. Every line below was checked with the drafting model.

| # | State | How it is reached | Outcome |
|---|---|---|---|
| 1 | fresh | cv-001, no action | `open`, no tick |
| 2 | back at the start | cv-001, g1 +1, restart | `open`, 0 moves, a tick |
| 3 | wrapped shift | cv-002, g1 +1 (shift 11 → 0) | `open`, 1 of 8 moves |
| 4 | mid-level | cv-081, first 3 witness turns (g1 +1 ×3) | `open`, 3 of 14 moves |
| 5 | largest vault | cv-096, first 9 witness turns (12 chambers; gates 6, 7 and 11) | `open`, 9 of 16 moves |
| 6 | out of moves | cv-001, g1 −1 ×7 (shift 5) | `open`, 7 of 7 moves |
| 7 | wrong hue | cv-001, witness, g1 +1, commit | `failedCommit:unmatched:1::` |
| 8 | leak only | cv-042, g1 +1 ×2, commit | `failedCommit:unmatched::3:` |
| 9 | wrong hue and leak | cv-062, witness, g1 +1, commit | `failedCommit:unmatched:4:5:` |
| 10 | wrong hue and clash | cv-061, witness, g1 +1, commit | `failedCommit:unmatched:1,4::1-2` |
| 11 | solved | cv-021, witness, commit | `solved` |
| 12 | everything solved | all 100 witnesses | `solved` |
| 13 | aided | cv-001, three hint requests | `open`, aided |
| 14 | guide facts and settings | cv-021 opened, its card recorded, tutorial step 3, tutorial off, marks on | `open` |

**Acceptance Scenarios**:

1. **Given** cv-081 after 3 turns, **When** the game is saved and restored, **Then** the level, all 9 shifts, the 3
   moves, the outcome, the progress and the settings are equal, and so is the digest.
2. **Given** a save, **When** it is restored twice, **Then** both restores give the same digest.
3. **Given** a restored game, **When** the player asks for an undo, **Then** it is refused, because the undo list is
   not kept, and nothing changes. A restart is accepted.
4. **Given** a fresh game saved before any action, **When** it is restored and the first action carries tick 0, **Then**
   it is accepted, as it would have been before the save.
5. **Given** a turn being swept with a preview when the app is suspended, **Then** the save holds the setting before the
   sweep, and the restored game shows no preview and no selection.
6. **Given** a reset, **Then** the game equals a fresh one and only its own save is cleared.

---

### User Story 2 - Old saves still open (Priority: P1)

A player whose save holds only the earlier progress value opens the game after an update.

**Why this priority**: an update must never cost a player their unlocked levels.

**Independent Test**: the 6 progress fixtures of R03-G16-07 migrate and keep every solved, unaided, card and tutorial
fact.

**Acceptance Scenarios**:

1. **Given** a schema 1 save whose last level is cv-021, **When** it is opened, **Then** cv-021 stands at its start with
   the same progress, default settings and no kept solutions. **Given** no last level, **then** cv-001 is opened.
2. **Given** a save of a newer schema, **Then** it is not opened, the shell shows its message with Reset, and nothing is
   overwritten until the player chooses Reset.
3. **Given** a damaged save, **Then** it is refused with a typed reason; the game never crashes and never shows a
   half-read state.

---

### User Story 3 - Best solutions are kept and can be watched (Priority: P2)

A solve with fewer moves than before is kept. The player can watch a kept solution step by step.

**Why this priority**: a kept, checkable best result is the reason to return to a solved level.

**Independent Test**: solve cv-002 the long way round and then the short way, watch the result, and compare the game
before and after watching.

**Acceptance Scenarios**:

1. **Given** cv-002 solved with 8 turns down, **When** it is solved again with 4 turns up, **Then** the 4-turn solution
   is kept. A later solve with 6 moves (5 up, 1 down) keeps it, and a tie keeps the older one.
2. **Given** a kept solution, **When** the player watches it, **Then** each Step applies its next action to a fresh copy
   of the level, the position reads "Step p of n", and the last step ends solved.
3. **Given** watching, **When** the player stops, **Then** the play they left is back, unchanged.
4. **Given** a failed check followed by an undo and then a solve, **Then** the kept solution holds exactly the turns
   that counted.
5. **Given** a level restored part-way and solved at once, **Then** the solve is recorded but no solution is kept, since
   the turns before the save are unknown. **Given** the restored level is restarted before its solve, or opened again
   after it, **Then** the next solve can be kept.

---

### User Story 4 - Complete the paid game offline (Priority: P1)

A player with the entitlement and no network plays from level 1 to level 100.

**Why this priority**: a paid game that needs a network to finish is not complete.

**Independent Test**: play all 100 stored witnesses through the game with bundled data only.

**Acceptance Scenarios**:

1. **Given** no network, **When** the game is prepared, **Then** every level, its solver and its witness come from the
   game's bundled data.
2. **Given** the 100 witnesses played in order, **Then** every level solves within its budget, 100 solutions are kept,
   and the level list reads "Every vault is open".
3. **Given** the game's sources, **Then** none refers to a store, payment, network, advertising, tracking or account
   interface. Whether the player may open the game is decided by the app shell before the game exists.

---

### User Story 5 - Nothing about the player leaves the device (Priority: P1)

The save holds game facts only, and is never sent anywhere.

**Why this priority**: privacy is a promise of the whole app; one game must not break it.

**Independent Test**: inspect the saves of all 14 states and scan the game's sources with the shared audit.

**Acceptance Scenarios**:

1. **Given** any save, **Then** its fields are exactly those of the save form and it is at most 65,536 bytes.
2. **Given** any save, **Then** it contains no clock value, device or user identifier, locale, name or location. The
   last tick is the game's step counter, not a time of day; the ticks of kept solutions are renumbered from 1.

### Edge Cases

- **Solved save:** restored solved. Every play action is refused as `levelEnded`; opening a level and watching work.
- **Out-of-moves save** (state 6): a turn is refused as `budgetExhausted`, a commit is judged, a restart is accepted.
- **Failed-check save:** still open with the same outcome. The next turn sets it to `open`; a repeated commit gives the
  same judgement.
- **Shift 11 and 12:** 11 is valid; 12 and −1 are refused, not reduced.
- **Outer vault moved:** a first shift other than 0 is refused.
- **Pinned gate moved:** cv-021 with gate 2 at 7 instead of 6 is refused.
- **Too near:** cv-001 at shift 3 with 2 moves is refused; its answer is 3 turns away.
- **The long way:** cv-002 at shift 3 with 8 moves is valid (8 turns down).
- **No tick:** valid only at 0 moves and `open`. With 1 move, or after a failed check, it is refused.
- **Tick too low:** a failed check stored with last tick moves − 1 leaves no tick for the commit and is refused.
- **Impossible:** refused as an outcome mismatch on every catalog level.
- **Judgement text not canonical:** a leading zero, a clash written as `2-1`, rooms or walls out of order, a missing
  colon or three empty lists is refused as `invalidPlay`.
- **Locked level:** a save on a level the progress does not open is refused.
- **Size:** 65,536 bytes are accepted for parsing; one byte more is refused before parsing.
- **Suspended while watching:** the save records the play left, not the watching.
- **Another level's solution that also solves:** cv-001's witness (g1 +1 ×3) also solves cv-023. Filed under cv-023 it
  is a true solution of that level and is kept: the check is the replay, not where the turns came from.
- **Hint level 3 shown, then a relaunch:** the play is still aided, so its solve is not marked unaided.
- **A damaged schema 1 progress:** the migration fails; the store's quarantine keeps the old file.
- **A schema 1 progress whose last level is not open:** honest play cannot write it. The progress decode accepts it, so
  the migration step passes; the save is then refused as `lockedLevel`.
- **Tutorial off:** a request to record a card changes nothing (FR-R03G1607-002).
- **Entitlement missing later** (for example after a refund): the shell does not open the game, and the stored save
  stays as it is. With the entitlement it opens again at the same state.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G1608-001**: The game MUST provide a saved state of payload schema 2 with the open level, the play (every
  chamber's shift, moves, last tick or none, outcome, aided flag), the progress of R03-G16-07, the kept solutions and
  the two settings. It MUST be one JSON object with sorted keys. It MUST NOT hold the undo list, the selection, a
  pending turn, the camera, the light tubes' beat, the celebration, the hint level shown, the watching position or the
  quality tier.
- **FR-R03G1608-002**: Restoring MUST check the play against its catalog level before it is used: valid setting, valid
  moves, valid last tick and valid outcome as defined above, in this order. Before that, the open level MUST be a
  catalog level and open under the progress. The first fault found names the reason; the full order of the save's checks
  is the one of contracts/persistence.md. Any failure MUST refuse the restore with a typed reason and change nothing.
- **FR-R03G1608-003**: A schema 1 save MUST migrate to schema 2 without losing a solved, unaided, card or tutorial fact.
  A save newer than schema 2 MUST be refused as newer.
- **FR-R03G1608-004**: The digest MUST cover the level id, the play's fingerprint, the aided flag, the progress and the
  kept solutions, and nothing else. A save followed by a restore MUST give the same digest.
- **FR-R03G1608-005**: A solve in normal play MUST keep the winning turns and the commit when they spend fewer moves
  than the kept solution; a tie keeps the old one. On restore each kept solution MUST be replayed on a fresh play of
  its level (at most 64 actions, all accepted, ending solved with the stated moves). The core MUST drop and count one
  that fails; the level stays solved. The app's engine then refuses the save as `snapshot.state-mismatch`, because the
  digest covers the kept solutions; its rule is not changed.
- **FR-R03G1608-006**: The game MUST be able to record in the progress, and so in the save, that the open level's idea
  card was seen and which tutorial step was reached. The step only grows. A request with nothing to record, or a card
  while the tutorial setting is off, is accepted and changes nothing. Both records are refused as `r03-g16.watching`
  while watching. The earlier games' controls, saves and digests MUST NOT change.
- **FR-R03G1608-007**: Watching MUST be a separate mode: start on a level with a kept solution, step one action, stop.
  A new start while watching replaces the watched solution. Play, level, hint and guide requests are refused meanwhile;
  the two settings stay usable. Watching MUST NOT change the play, the progress or the kept solutions.
- **FR-R03G1608-008**: Every invalid request MUST be refused with a stable code and leave the digest unchanged:
  - `r03-g16.locked`, `.no-solution`, `.watch-end`, `.watching` and `.not-whole` for the session's rules;
  - `r03-g16.<reason>` for the play's own refusals, for example `r03-g16.pinnedGate` and `r03-g16.budgetExhausted`;
  - `r03-g16.save.<case>` for a refused save: `damaged`, `tooLarge`, `unknownLevel`, `lockedLevel`, `invalidPlay`,
    `statusMismatch`, `badSolution` (strict reading only), `badSettings`;
  - the shared input check's own codes: `action.unknown-control`, `action.wrong-value-count`, `action.non-finite` and
    `action.out-of-range`.

  The first two groups reach the app with the shared prefix `action.rule.`. A save that the core refuses reaches it as
  the engine's `snapshot.corrupt`, with the typed reason in its text; a newer schema as `snapshot.newer-schema`.
- **FR-R03G1608-009**: All 100 levels, the solver and the witnesses MUST come from bundled data. Preparing, playing,
  saving, restoring and completing the game MUST need no network, store, account or permission. The entitlement MUST be
  decided by the app's shared purchase controller before the game is opened; the game MUST NOT read or store it.
- **FR-R03G1608-010**: The game's sources MUST NOT refer to a network, store, payment, advertising, tracking, identifier
  or account interface. The shared audit MUST scan every shipped source of the game and fail when one appears. The names
  it looks for MUST stay in test targets.
- **FR-R03G1608-011**: A save larger than 65,536 bytes MUST be refused before parsing. Every honest save MUST fit. A
  test proves it with an upper bound computed from the catalog and the exact JSON text of an action, and it builds,
  measures and restores a large save whose kept solutions all replay. If the bound does not fit, the feature stops for a
  plan decision; the limit is not raised silently.
- **FR-R03G1608-012**: Reset MUST return the game to a fresh preparation; the quality tier stays, since it is no game
  state. The stored file is removed by the shell (`SavedStateStore.remove`, one experience id), never by the game. Every
  rule shared with an earlier game MUST be a shared VisualCore piece, and the nine integrated round-three games' save
  bytes, digests, controls and refusal codes MUST stay unchanged.

### Input schema (proposal)

| Field | Type | Default | Meaning |
|-------|------|---------|---------|
| `tutorial` | Bool | true | Show instructions and idea cards (R03-G16-07). |
| `clues` | system / on / off | system | Draw the colour-independent marks (R03-G16-07). |

| Control | Values | Source |
|---|---|---|
| `vault.turn` | gate 1 … 11, direction −1 … 1 | this game |
| `play.undo`, `play.redo`, `play.restart`, `play.commit` | none | shared |
| `level.open`, `watch.start` | level 1 … 100 | shared |
| `hint.next`, `watch.step`, `watch.stop` | none | shared |
| `settings.tutorial`, `settings.clues` | 0 … 1, 0 … 2 | shared |
| `guide.card`; `guide.step` | none; 0 … 4 | new, shared and opt-in |

### Key Entities

- **Saved state (schema 2)**: open level, play state, progress, kept solutions, settings.
- **Play state**: level fingerprint, shifts, moves, last tick or none, outcome. The save leaves the fingerprint out,
  because the level id names the level.
- **Kept solution**: level id, winning actions, moves spent.
- **Restore refusal**: a typed reason with a stable code.
- **Watching position**: read as "Step p of n".

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-R03G1608-001**: 14 of 14 states of User Story 1 restore to the same digest on the host and on iOS 27.2, and the
  digests of the two are equal.
- **SC-R03G1608-002**: 6 of 6 schema 1 fixtures migrate with every solved, unaided, card and tutorial fact kept.
- **SC-R03G1608-003**: 57 of 57 malformed saves (data-model.md) are each refused with their expected reason: at least
  one per refusal case and one per check of FR-R03G1608-002, the parity, pinned-gate and tick cases included. A schema 3
  save and a damaged schema 1 progress are refused too. None crashes.
- **SC-R03G1608-004**: Playing the 100 witnesses solves 100 of 100 levels and keeps 100 solutions, and all 100 replay to
  a solve.
- **SC-R03G1608-005**: The privacy audit scans every shipped source of the game and finds 0 forbidden references. A
  seeded one is found. The nine integrated games' audits still find 0.
- **SC-R03G1608-006**: The upper bound of every honest save and the large built save are at most 65,536 bytes. Saving
  plus restoring the built save takes less than 1 second on the host (printed, never asserted on CI).
- **SC-R03G1608-007**: Watching the kept witnesses of cv-001, cv-041 and cv-096 shows "Step p of n" for every step (n is
  4, 10 and 15, the commit included), ends solved, and leaves the digest as it was. A recorded card and tutorial step
  survive a save and a restore.
- **SC-R03G1608-008**: On iOS 27.2, two pairs of stills from the real renderer are equal byte for byte: cv-081 after 3
  turns before saving and after restoring; the last watched step of cv-041 and its solved vault drawn directly. The iOS
  26.5 set, at most 2/255 apart per channel, is made at X-R03-G16.

## Non-functional guardrails

- **Determinism.** No clock, random source, network or device state is read. Integers, booleans, `null` and fixed texts
  only; a fraction in an action is refused.
- **Bounds.** A restore replays at most 100 solutions of at most 64 actions and makes one judgement of the open play.
  The save is at most 64 KiB.
- **Code-only visuals.** The stills are captured from the GL renderer with the look of R03-G16-05. No mockup, no image
  asset and no GLSL change.
- **Shared changes.** Each lift carries `///` docs, an API baseline update, tests and the reference regression in two
  chunks. The adopting game's pinned digests prove that nothing changed for it.
- **Short tests.** The restore rule is compared with a search of all walks on a few small levels, not on all 100.

## Replay, invalid actions, UI and limits

- **Replay strategy.** A kept solution is a list of actions replayed on a fresh play of its level. The current play is
  restored by its checked state, not by replay, so its undo list starts empty.
- **Response to an invalid action.** The request is refused with its code, nothing changes, and the R03-G16-06 text is
  announced.
- **UI behaviour** (built by the presenter of R03-G16-10): Watch on a solved level with a kept solution; Step and Stop
  while watching, with "Step p of n" as the value; Undo disabled after a restore until a new turn. The shell owns Reset
  and the recoverable message. After a restore there is no selection, no preview and no celebration; the camera is the
  authored first view.
- **Limits.** 100 levels; 2 … 12 chambers; 1 … 3 turnable gates in this catalog (the format allows 4); budgets 6 … 18
  (the format allows 60); 64 actions per kept solution; 65,536 bytes per save; one level watched at a time.

## Counterexamples (real cases the feature must catch)

1. **Solved but for a star.** A save claims that cv-042 is `solved` after g1 +1 ×2, with 2 moves. Room 1 shows its hue
   9, as asked, but room 3 is lit and its star wants darkness. A check of the hue targets alone would believe it. The
   commit there gives `unmatched::3:`, so the save is refused as an outcome mismatch.
2. **Enough moves, but the wrong number.** A save holds cv-001 at its answer, shift 3, with 4 moves and `open`. That is
   within the budget of 7 and above the 3 turns needed, so a range check accepts it. On a ring of 12 every way there has
   an odd number of turns: 3, 9 and so on, or 5 and 7 with a turn back and forth. No play holds 4. Refused as an
   invalid play.
3. **A solution filed under the wrong level.** The save lists cv-002's witness (g1 +1 ×4, commit) under cv-001. Both
   levels have one gate `g1`, so every action is accepted and the budget holds. The play ends at hue 7 instead of 6.
   Only the final judgement shows it: the core drops the solution, counts 1 and keeps cv-001 solved.

## Impossible states

- A solved outcome at a setting that does not solve; `impossible` on a catalog level.
- Moves above the budget, below the distance from the start, or of the other parity.
- Moves or a judged outcome without a tick.
- A shift outside 0 … 11, an outer vault not at 0, a pinned gate away from its start.
- A play on a locked level; a kept solution for an unsolved level; watching without a kept solution.
- A schema above 2 opened; a save with an extra field.
- A tutorial step that goes back; a card recorded for a level that has none.
- Purchase, price or entitlement data in the game or its save.

## Rejection as a duplicate

This feature is rejected as a duplicate if it writes its own state store, migration chain, digest, progress value,
catalog cache, save envelope, session or watching mode, or if it copies a rule that another game holds privately instead
of lifting it (L1).

## Exit gates

Each is proven by a recorded run-check with exit 0, never by a checkbox:

- Host tests of the solutions, the play restore, the save, the migration, the experience core, the 100-level completion
  and the privacy audit; digests are pinned after two agreeing runs. The earlier Color Vaults suites pass unchanged.
- Host tests of every lift; the adopting game's suites and package manifest check; the nine integrated games unchanged.
- One iOS 27.2 pass of the persistence suites and the stills, from the export.
- API baseline and documentation checks, the CI group mirror for Color Vaults, the VisualCore host suite, the reference
  regression in two chunks if VisualCore changes, script tests, docs; the catalog check last.
- Converge until nothing is appended.
- **Later gates.** R03-G16-10 writes the stored example of save schema 1 through the shared `SchemaOneExampling`
  (`VC/VisualCoreExperience/SchemaOneExampling.swift:19`), as Polar Waveglass did at R03-G09-10. X-R03-G16 registers it,
  because this gate raises the schema from 1 to 2. One example is needed: schema 1, the fresh progress.
- **Repair owed by R03-G16-10:** the nine integrated round-three games adopt `guide.card` and `guide.step`, so that a
  relaunch keeps their seen cards and tutorial step. It is done when, for each of the nine, a test shows that a card and
  a tutorial step sent by its presenter survive a save and a restore, and that a save written before the repair still
  restores with the same digest. X-R03-G16 does not start before that.
- **Device items** after ImplementationLock-100: termination and relaunch, and airplane-mode completion, on D1 … D3.

## Proposed files (not yet built)

Under `Packages/ExperiencesRound03/ColorVaults/`:

- `Core/ColorVaultsSolutions.swift`: action roles, kept solution, replay check.
- `Core/ColorVaultsPlay.swift` (edit): the play state, the outcome parser, the restore check and the restoring
  initializer.
- `Scene/ColorVaultsSave.swift`: codes, catalog cache, the game type and the saved state.
- `Scene/ColorVaultsExperienceCore.swift`: controls, digest domain, quality tier.
- `CoreTests/`: `ColorVaultsSolutionsTests.swift`, `ColorVaultsPlayRestoreTests.swift`,
  `ColorVaultsPrivacyAuditTests.swift`.
- `SceneTests/`: `ColorVaultsSaveTests.swift`, `ColorVaultsExperienceCoreTests.swift`, `Fixtures/save-fixtures.json`.
- `ExperienceTests/ColorVaultsPersistenceStillTests.swift`.

Elsewhere:

- `Packages/ExperiencesRound03/Package.swift` (edit): `VisualCorePersistence` for the scene target and its tests.
- `docs/apps/color-vaults/stills-persistence/ios27/`: four stills with their SHA-256 list.
- For L1: `PlayRestoreCheck.swift`, `PuzzleSaveParts.swift`, their tests, and the adoption in Polar
  Waveglass's play and save with its package manifest.
- For L2: `PuzzleSession.swift`, `PuzzleCoreParts.swift`, `PuzzleExperienceCore.swift` and their tests.

## Assumptions

- The progress value of R03-G16-07 is the only earlier save form, so 1 → 2 is the only migration step.
- The shell saves at suspension and at safe points, and owns Reset, quarantine and the recoverable message.
- The entitlement check of the shell exists (`Apps/VisualCore/App/AppModel.swift:331-332`). How the store answers
  without a network is the purchase controller's matter and is not tested here.
- The presenter of R03-G16-10 sends the guide records when a card is shown and when a tutorial step completes.
- The stored curriculum does not change between this gate and release.
