# Research: R03-G08-08 — Phase Prism persistence, privacy and offline paid completion

Every decision below was checked read-only in the committed code on 2026-12-11. Unbuilt properties are proposals
until the implement step proves them.

## §0 Public APIs checked in code (read-only, 2026-12-11)

- `PhasePrismPlay` (`Core/PhasePrismPlay.swift`): `init(level:)`, `level`, `state`, `mutating apply(_:) ->
  Result<PrismPlayState, PrismRejection>`; a private `SnapshotHistory<Snapshot>` of (setting, moves). An ended
  outcome (`solved`, `impossible`) refuses every action with `levelEnded`; a tick ≤ `lastTick` is `staleTick`; undo,
  redo and restart restore a snapshot with outcome `open`; a commit judges the current setting
  (`PhasePrismCrystal.judge`) and keeps it: `solved`, `impossible` or `failedCommit(judgement)`.
- `PrismPlayState(levelFingerprint:setting:moves:lastTick:outcome:)`: the initializer is **internal**; `fingerprint`
  covers the level fingerprint, phases, harmonics, moves and the outcome text, not the tick.
- `PrismOutcome`: `open`, `failedCommit(PrismJudgement)`, `solved`, `impossible`; `canonicalText` ("open",
  "failedCommit " + judgement text, "solved", "impossible"); `hasEnded`. No parser exists.
- `PrismJudgement`: `solved`, `beadDim(packet:layer:lane:numerator:denominator:)`,
  `trapLit(trap:packet:numerator:denominator:)`, `impossible`; `canonicalText` "beadDim:<p>,<k>,<lane>,<n>/<d>",
  "trapLit:<t>,<p>,<n>/<d>". No parser exists.
- `PhasePrismAction` (`Codable`, synthesized): `phase(chamber:direction:tick:)`, `harmonic(packet:direction:tick:)`,
  `undo/redo/restart/commit(tick:)`; `tick`; `control` ("chamber.<c>", "harmonic.<p>", "undo", …).
- `PrismRejectReason` raw values: `levelEnded`, `staleTick`, `unknownControl`, `badDirection`, `fixedChamber`,
  `harmonicLocked`, `budgetExhausted`, `nothingToUndo`, `nothingToRedo`. `PrismRejection(reason:)` carries `reason`
  and `cue`.
- `PhasePrismCrystal.stepped(_:_:variable:direction:)`, `judge(_:_:)` and `dialSteps(_:from:to:) -> Int?` (the sum of
  ring distances over adjustable chambers (ring of 4) and adjustable packets (ring of |allowed|); nil when a length
  differs, a fixed chamber or one-harmonic packet differs, or a harmonic is not allowed; phases taken modulo 4).
- `PhasePrismLevel` (format limits): lanes 2 … 6, layers 1 … 8, chambers 1 … 24 (at most 8 adjustable), packets 1 … 3,
  allowed harmonics 1 … 4 entries within 1 … 4, budget 1 … 60; `startSetting`, `fingerprint`, `budget`,
  `certifiedImpossible`, `chambers[i].adjustable`, `packets[i].isAdjustable`, `packets[i].allowed`.
- `PrismCurriculum.load() throws(PrismCurriculumError)`, `entries: [PrismCurriculumEntry]` with `index`, `band`,
  `level`, `target`, `moves: [PrismMove]`, `moveCount`; `PrismCurriculumError: ReasonCodedError`.
- `PrismProgress = LevelProgress<PrismLevelRules>` (R03-G08-07): prefix "pp-", schema 1.
- Shared: `PuzzleGame` (`PuzzleSave.swift` line 31; `maxSaveBytes` defaults to 65,536), `PuzzleSessionGame`
  (`PuzzleSession.swift` line 51: `perform`, `end(of:)`, `movesSpent`, `fingerprint`), `PuzzleExperienceCore`
  (`PuzzleExperienceCore.swift` line 34), `PuzzleMoveResult` (`rejected(String)`, `moved`, `committed(solved:)`),
  `PuzzleEnd` (`solved`, `failed`), `TraceableAction` with `TraceKind` (`move`, `undo`, `redo`, `restart`, `commit`),
  `KeptSolutions.verifies(_:levelID:fresh:apply:solvedMoves:)` and `reconcile(_:levels:verifies:)`,
  `PlayRestoreCheck` (`valid`, `invalidPlay`, `statusMismatch`; `countersInRange(movesSpent:budget:lastTick:)` =
  0 ≤ moves ≤ budget and lastTick ≥ 0; `status(_:playing:committed:)`), `BundledCatalogCache`, `StrictJSON`.
- Package: `PhasePrismCore` links VisualCoreMath and VisualCoreSimulation; `PhasePrismScene` links VisualCoreScenes,
  Math, ShaderSource, EffectsGraph, Parameters, Diagnostics, Experience, Simulation (no VisualCorePersistence);
  `PhasePrismCoreTests` link Math and Simulation; `PhasePrismSceneTests` link nine VisualCore products, not
  VisualCorePersistence.

## D1 What is shared, and what is lifted

- **Copy check** (read-only, the three Bessel Fountain R03-G07-08 files against Gradient Locksmith's and Color Alchemy
  Spires', names normalised): what remains per game is either the game's own enum switches (`traceKind`,
  `renumbered`, the play object's keys, `state(from:level:)`'s field parsing, `end(of:)`'s status switch, the
  experience core's controls and `playAction`) or one-line calls into shared pieces (`KeptSolutions.verifies` and
  `reconcile`, `BundledCatalogCache`, `PlayRestoreCheck`, `StrictJSON`, `PuzzleSaveRefusal.check`).
- **One exception, lifted (L1).** `perform(_:on:)` has the identical 8-line body in six games (Bessel Fountain,
  Gradient Locksmith, Color Alchemy Spires, Prism Symphony, Ripple Clockwork, Harmonic Archipelago): refusal → the
  reason's raw value, commit → `committed(solved:)`, otherwise `moved`. Phase Prism would be the seventh copy. Since
  `TraceableAction.traceKind` already says which action is a commit, the mapping needs no per-game conformance:
  `PuzzleMoveResult.init<Action: TraceableAction, State, Failure: Error>(_ action: Action, _ result: Result<State,
  Failure>, reason: (Failure) -> String, solved: (State) -> Bool)` in VisualCoreExperience. Each game's `perform`
  becomes one call. The six games adopt it; their refusal codes, bytes, digests and every test stay as they are (the
  adoption is proven by their unchanged save and experience-core suites). Rejected: a shared `perform` default on
  `PuzzleSessionGame` (it needs a new protocol over each game's play and rejection types: six adoptions for the same
  lines); leaving it per game (a seventh copy against the owner ruling of 2026-12-03).
- **Not lifted:** the `verifies` closure triple and the catalog-entry map of `reconcile` are already single calls into
  `KeptSolutions` whose closures name the game's own types; the catalog cache enum is a thin `BundledCatalogCache`
  wrapper (R03-G06-08 decision). `restoreCheck` is game logic.

## D2 Prism's trace and kept solutions

- **Decision:** `PhasePrismAction: TraceableAction`: `phase` and `harmonic` are `move`; undo, redo, restart and commit
  are themselves; `renumbered(tick:)` keeps every field but the tick; `static func commit(tick:)` builds
  `.commit(tick:)`. Typealiases `PrismKeptSolution = KeptSolution<PhasePrismAction>`, `PrismTrace =
  ActionTrace<PhasePrismAction>`; `PrismSolutions.verifies(_:level:)` (`KeptSolutions.verifies` with `fresh:
  PhasePrismPlay(level:)`, `apply` false on failure, `solvedMoves` the moves when the outcome is `solved`) and
  `reconcile(_:catalog:)` over `catalog.entries`.
- Honest kept solutions in this catalog have at most 13 actions (budget ≤ 12, then the commit); the level format's
  budget 60 keeps every honest solution within the shared 64-action limit.

## D3 Play restore (the closed-form check, spec Session 2026-12-11 Q1)

- **Decision:** `PhasePrismPlay.restoreCheck(level:state:) -> PlayRestoreCheck`, in this order (any failure is
  `invalidPlay`):
  1. the level fingerprint equals the level's; phase count = chamber count; harmonic count = packet count;
  2. every phase in 0 … 3 (not reduced modulo 4); a fixed chamber at its start phase;
  3. every harmonic in its packet's `allowed` list; a one-harmonic packet at its start harmonic (implied: its list
     has one entry);
  4. `PlayRestoreCheck.countersInRange(movesSpent: moves, budget: level.budget, lastTick:)`;
  5. moves ≥ `PhasePrismCrystal.dialSteps(level, from: level.startSetting, to: setting)` (non-nil after 1–3), with
     the parity condition below;
  6. lastTick ≥ moves, and lastTick ≥ moves + 1 when the outcome is not `open` (every one of the moves was a step at
     its own tick, and the commit came after them at a later tick; this is stricter than the spec's "≥ 1" and implies
     it; the analysis step aligns the spec text).
  Then the outcome through `PlayRestoreCheck.status(_:playing: .open, committed:)`, where `committed` is the outcome
  a commit gives at that setting (`solved`, `impossible` or `failedCommit(judge(level, setting))`); a mismatch is
  `statusMismatch`. `init?(level:restoring:)` keeps the state exactly (tick included) with empty undo and redo
  lists; nil unless `valid`.
- **Why this is the reachable set, and the parity refinement.** Every snapshot the play holds is the start setting
  followed by exactly `moves` ±1 dial turns on adjustable variables (undo and redo restore such snapshots, restart
  returns to the start with 0). Per variable, a walk of w turns ends at ring distance d_i ≤ w. On a ring of even size
  (every chamber's ring of 4; a packet with 2 or 4 allowed harmonics) w − d_i is even; only a ring of 3 (a packet with
  3 allowed harmonics) can change the parity: w − d_i = 1 needs d_i = 1 (w = 2), and from d_i = 0 the least odd excess
  is 3. So with d the dial distance and m the moves, the play can hold the setting at m moves exactly when:
  (a) the level has no adjustable variable and m = 0; or (b) d ≤ m ≤ budget and m − d is even; or (c) d ≤ m ≤ budget,
  m − d is odd, and some adjustable packet with 3 allowed harmonics has d_p = 1, or has d_p = 0 with m − d ≥ 3. The
  clarified rule "moves ≥ dialSteps" is necessary but not sufficient; the implement step adds the parity condition (a
  closed form, no search) and a host test proving the rule equal to a breadth-first enumeration of every (setting,
  moves) pair on the four smallest catalog levels and on two synthetic levels (one with a 3-entry packet, one with no
  adjustable variable). The analysis step aligns the spec text (FR-002, Edge Cases).
- `PrismOutcome(canonicalText:)` and `PrismJudgement(canonicalText:)` are the exact inverses of `canonicalText`
  (integers through `CurriculumText.canonicalInteger`: decimal, no sign, no leading zero); any other string is nil.
- `PrismPlayState` gains a public initializer with the same fields (today's is internal), so the save can build a
  state to check.

## D4 Save form and canonical JSON

- **Decision:** the shared `PuzzleSave` with play keys `aided`, `harmonics`, `lastTick`, `moves`, `outcome`,
  `phases`. `PhasePrismGame.state(from:level:)` parses `phases` and `harmonics` as arrays of integers
  (`StrictJSON`; anything else `damaged`), `moves` and `lastTick` as integers, `outcome` as a string (not a string:
  `damaged`; unknown text: `invalidPlay`), then `restoreCheck` through `PuzzleSaveRefusal.check`.

## D5 Migration 1 → 2

- **Decision:** the shared `PuzzleSave.migrateOneToTwo` (it opens `last` or `PrismLevelRules`' first id "pp-001"); no
  game code. The registered schema 1 example belongs to R03-G08-10 (spec Session 2026-12-11 Q4).

## D6 Controls, hint ladder and refusals

- **Decision:** 13 controls: `prism.phase [chamber 0…23, direction −1…1]`, `prism.harmonic [packet 0…2, direction
  −1…1]` (the level format's ranges; the play refuses a chamber or packet its level lacks as `unknownControl`, a fixed
  chamber as `fixedChamber`, a one-harmonic packet as `harmonicLocked`, direction 0 as `badDirection`), then the shared
  tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)` (11 ids). Refusals `r03-g08.<reason raw
  value>` and the session's `r03-g08.locked`, `.not-whole`, `.watching`, `.no-solution`, `.watch-end`.

## D7 Digest

- **Decision:** domain "r03-g08.phase-prism.v2" through the shared `PuzzleSession.writeDigest`: level id, play
  fingerprint, aided flag, progress digest, kept solutions; nothing else (no tick, no presentation).

## D8 Largest save

- **Decision:** the shared 65,536 holds (spec Session 2026-12-11 Q5); Phase Prism declares no `maxSaveBytes`. Bound
  case: 100 levels solved, each kept solution using its full budget (681 turns, 100 commits), every turn at its
  longest encoding; plan-time count ≈ 39,006 bytes of kept solutions, plus progress of 100 solved levels and one play.
  The host test builds the largest honest save (each witness, then +1/−1 pairs on an adjustable dial to fill the
  even part of the slack; an odd remainder is left unspent), measures it exactly, asserts ≤ 65,536, and measures save
  plus restore (asserted locally only).
- **Measured (implement round 2, 2026-12-11; `PROBE worst-case-save`, run-check prism-host-pinned):** the honest
  padded save keeps 641 turns, not 681: 40 levels have an odd slack and leave one move unspent. With 100 commits that
  is 741 actions. The longest action is the harmonic form (`{"harmonic":{"direction":-1,"packet":2,"tick":t}}`),
  2 bytes longer than the phase form counted above, so the full-budget bound is 40,369 bytes of kept solutions. The
  measured save is 38,835 bytes (36,691 of kept solutions), and save plus restore took 119.9 ms. The conclusion stands:
  it fits the shared 65,536.

## D9 Privacy audit

- **Decision:** `CoreTests/PhasePrismPrivacyAuditTests.swift` calls `SourcePrivacyAudit.scan(directory:)` on
  `PhasePrism/Core`, `Scene` and `Experience` (through `#filePath`): 0 findings; a seeded source string built at run
  time must fail.

## D10 Offline completion, proof states and stills

- **Decision:** a host test plays the 100 witnesses through the core (`level.open n`, each witness move as
  `prism.phase [chamber, direction]` or `prism.harmonic [packet, direction]`, then `play.commit`): 100 solved and
  kept, 100 reconcile.
- **US1 states** (spec Session 2026-12-11 Q3): the twelve named step lists of the spec, each outcome kind asserted
  before saving.
- **Stills** (spec Session 2026-12-11 Q2): the R03-G08-05 lit drawing at the highest tier, the authored first view,
  390 × 844, frame time 0, no selection, clues off: pp-081 after its first 3 witness turns, before the save and after
  the restore; and the last watching step of pp-041's kept witness solution against its solved witness frame drawn
  directly. Byte-equal pairs; `docs/apps/phase-prism/stills-persistence/<runtime>/` with `SHA256SUMS`; across runtimes
  within 2/255.
