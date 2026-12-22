# Research: R03-G09-08 — Polar Waveglass persistence, privacy and offline paid completion

Every decision below was checked read-only in the committed code on 2026-12-22. Unbuilt properties are proposals
until the implement step proves them.

## §0 Public APIs checked in code (read-only, 2026-12-22)

- `PolarWaveglassPlay` (`Core/PolarWaveglassPlay.swift`): `init(level:)`, `level`, `setting`, `moves`, `tick: Int?`
  (nil before the first accepted action), `outcome`, `canUndo`, `canRedo`, `fingerprint`, `mutating apply(_:) ->
  Result<Outcome, ActionRejected>`; a private `SnapshotHistory<Snapshot>` of (setting, moves). There is no state type
  and no restoring initializer. A commit records nothing in the history (`failedCommit` keeps setting, moves and
  history), so `TraceableAction.commitEntersHistory` must be false (R03-G08-08 L2), as Phase Prism's.
- `PolarWaveglassPlay.Outcome`: `open`, `failedCommit(PolarJudgement)`, `solved`, `impossible`; `canonicalText`;
  `hasEnded`. No parser exists. `PolarJudgement.canonicalText`: "solved", "gateMissed:<g>",
  "crestOutsideWindow:<g>,<r>", "strayCrest:<s>,<r>", "shardCrossed:<k>,<lo>,<hi>", "impossible"; an internal parser
  `PolarCurriculum.judgement(text:)` (canonical decimals, used for the stored contrasts) exists in the Core target.
- `PolarWaveglassAction` (`Codable`, synthesized): `step(control:direction:tick:)`, `undo/redo/restart/commit(tick:)`;
  `tick`; `control` (the dial id, "undo", "redo", "restart", "commit").
- `ActionRejected.Reason` raw values: `levelEnded`, `staleTick`, `unknownControl`, `badDirection`, `fixedDial`,
  `budgetExhausted`, `nothingToUndo`, `nothingToRedo`; `ActionRejected(reason:)` carries `reason` and `cue`.
- `PolarWaveglassRim.stepped(_:_:variable:direction:)`, `judge(_:_:)` and `dialSteps(_:from:to:) -> Int?`.
- `PolarWaveglassLevel` (format limits): lenses 1 … 4, allowed petals within 1 … 6, allowed amplitudes within 1 … 4,
  twist 0 … 23 with `twistAdjustable`, gates 1 … 12, shards 0 … 24, budget 1 … 60; `startSetting`, `fingerprint`,
  `lenses[i].petalsAdjustable`, `amplitudeAdjustable`, `isAdjustable`; `PolarWaveglassLevel.spokes` = 24.
- `PolarCurriculum.load()`, `entries` with `level`, `target`, `moves`, `moveCount`, `contrast`; prefix "pw-".
- `PolarProgress = LevelProgress<PolarLevelRules>` (R03-G09-07): schema 1, `last` may be `null`.
- `PolarGuideFeedback.hint(level:play:ladderLevel:budget:)` (R03-G09-07) over the shared `HintLadder`.
- Shared: `PuzzleGame` (`maxSaveBytes` default 65,536), `PuzzleSessionGame` (`perform`, `end(of:)`, `movesSpent`,
  `fingerprint`), `PuzzleExperienceCore`, `PuzzleMoveResult` with the R03-G08-08 initializer
  `init(_:_:reason:solved:)`, `PuzzleEnd`, `TraceableAction` (`traceKind`, `renumbered(tick:)`, `commit(tick:)`,
  `commitEntersHistory`), `KeptSolutions.verifies(_:levelID:fresh:apply:solvedMoves:)` and
  `reconcile(_:levels:verifies:)`, `PlayRestoreCheck` (`valid`, `invalidPlay`, `statusMismatch`;
  `countersInRange(movesSpent:budget:lastTick:)` takes an `Int` tick; `status(_:playing:committed:)`),
  `BundledCatalogCache`, `StrictJSON` (`integer`, `boolean`, `object`, `canonical`: `JSONSerialization` writes
  `NSNull` as `null`), `RingTurns` (`distance`, `stepped`, `plan`, `wrapped`, `costRows`, `steps`).
- Package: `PolarWaveglassCore` links Math, Simulation, Experience; `PolarWaveglassScene` links Scenes, Math,
  ShaderSource, EffectsGraph, Parameters, Diagnostics, Simulation, Experience (no Persistence);
  `PolarWaveglassCoreTests` link Math, Simulation, Experience, TestSupport; `PolarWaveglassSceneTests` link nine
  VisualCore products, not Persistence.

## D1 What is shared, and what is lifted

- **Copy check** (read-only: Phase Prism's `PhasePrismSolutions.swift`, `PhasePrismSave.swift`,
  `PhasePrismExperienceCore.swift` and the restore section of `PhasePrismPlay.swift` against what Polar needs, names
  normalised): what remains per game is the game's own enum switches (`traceKind`, `renumbered`, the play object's
  keys, `state(from:level:)`'s field parsing, `end(of:)`, the controls and `playAction`) or one-line calls into shared
  pieces (`KeptSolutions`, `BundledCatalogCache`, `PlayRestoreCheck.status`, `StrictJSON`, `PuzzleSaveRefusal.check`,
  `PuzzleMoveResult`).
- **One exception, lifted (L1).** Phase Prism's private `reachable(level:setting:moves:distance:)` decides whether
  independent dial rings, each at its ring distance from the start, are reached in exactly m ±1 steps: no ring → m = 0;
  an even excess m − d always; an odd excess only through a ring of odd size c with excess ≥ c − 2δ. Polar Waveglass
  needs the same rule over its rings (|allowed petals|, |allowed amplitudes| and 24), so it would be a second copy.
  Lifted as `RingTurns.holds(moves:sizes:distances:) -> Bool` in VisualCoreMath (sizes ≥ 2, 0 ≤ distance ≤ size / 2;
  false for a negative `moves`, mismatched counts or a bad size or distance). Phase Prism's `reachable` becomes one
  call with its adjustable chambers (size 4) and adjustable packets (size |allowed|); Phase Prism's ring of 3 case
  "δ = 1, or δ = 0 with excess ≥ 3" is exactly c − 2δ ≤ excess for c = 3. Its verdicts, bytes, digests and every test
  (its breadth-first proof included) stay as they are. Rejected: leaving it per game (a second copy against the owner
  ruling of 2026-12-03); a search at restore (needless for a closed form).
- **Not lifted:** the tick rule (Polar's play has a `nil` tick and accepts tick 0 first, Phase Prism's does not; a
  shared form would need two variants for two games); the `verifies` closure triple and the catalog-entry map of
  `reconcile` (single calls into `KeptSolutions` naming the game's own types); the catalog cache enum (a thin
  `BundledCatalogCache` wrapper, R03-G06-08 decision); `Outcome(canonicalText:)` (game text).

## D2 Polar's trace and kept solutions

- **Decision:** `PolarWaveglassAction: TraceableAction`: `step` is `move`; undo, redo, restart and commit are
  themselves; `renumbered(tick:)` keeps every field but the tick; `static func commit(tick:)` is the case;
  `commitEntersHistory` false (the play records nothing for a commit). Typealiases `PolarKeptSolution =
  KeptSolution<PolarWaveglassAction>`, `PolarTrace = ActionTrace<PolarWaveglassAction>`; `PolarSolutions.verifies(_:
  level:)` (`fresh: PolarWaveglassPlay(level:)`, `apply` false on failure, `solvedMoves` the moves when solved) and
  `reconcile(_:catalog:)` over `catalog.entries`.
- Honest kept solutions in this catalog have at most 15 actions (budget ≤ 14, then the commit); the format's budget 60
  keeps every honest solution within the shared 64-action limit.

## D3 Play state and restore (spec Session 2026-12-22 Q1)

- **Decision:** `public struct PolarPlayState: Hashable, Sendable` with `levelFingerprint`, `setting`, `moves`,
  `lastTick: Int?`, `outcome` and a public memberwise initializer; `fingerprint` equal to the play's (the play's
  `fingerprint` forwards to its state, unchanged bytes). `PolarWaveglassPlay.state` (get) gives it.
- `PolarWaveglassPlay.restoreCheck(level:state:) -> PlayRestoreCheck`, in order (any failure `invalidPlay`):
  1. level fingerprint equal; each list's length = lens count;
  2. every petal count in its lens's `allowedPetals`, every amplitude in its `allowedAmplitudes`;
  3. every twist in 0 … 23 (not reduced), a twist that is not adjustable at its start;
  4. 0 ≤ moves ≤ budget;
  5. d = `PolarWaveglassRim.dialSteps(level, from: level.startSetting, to: setting)` (non-nil after 1–3) and
     `RingTurns.holds(moves:sizes:distances:)` over the adjustable dials (L1; implies moves ≥ d);
  6. tick: `nil` only with moves 0 and `open`; otherwise ≥ 0, ≥ moves − 1 when `open`, ≥ moves otherwise.
  Then `PlayRestoreCheck.status(_:playing: .open, committed:)` with the outcome a commit gives at that setting (the
  play's own private `committedOutcome`, reused); a mismatch is `statusMismatch`.
- `init?(level:restoring:)` sets setting, moves, tick and outcome exactly, empty undo and redo; nil unless `valid`.
- `Outcome(canonicalText:)`: "open", "solved", "impossible", or "failedCommit " + a text
  `PolarCurriculum.judgement(text:)` reads, with the round trip `canonicalText == text`; nil otherwise. `PolarJudgement`
  gains no public parser (the internal one is reused in the same module).
- **Proof:** planning probe (plan.md): 463,772 (setting, moves) pairs on all 100 levels, closed form = walk search;
  the host test repeats it in Swift on the 10 smallest levels and two synthetic levels.

## D4 Save form and canonical JSON

- **Decision:** the shared `PuzzleSave` with play keys `aided`, `amplitudes`, `lastTick`, `moves`, `outcome`,
  `petals`, `twists`. `playObject` writes `lastTick` as `NSNull()` when nil (canonical `null`).
  `PolarWaveglassGame.state(from:level:)` parses the three lists with `PuzzleSaveParts.integers` (else `damaged`),
  `moves` with `StrictJSON.integer`, `lastTick` as `NSNull` → nil or an integer (else `damaged`), `outcome` as a
  string (not a string: `damaged`; unknown text: `invalidPlay`), then `restoreCheck` through
  `PuzzleSaveRefusal.check`.

## D5 Migration 1 → 2

- **Decision:** the shared `PuzzleSave.migrateOneToTwo` (it opens `last` or "pw-001"); the fresh play has tick `nil`,
  so the migrated play object carries `"lastTick":null`. The registered schema 1 example belongs to R03-G09-10 (spec
  Session 2026-12-22 Q4).

## D6 Controls, hint ladder and refusals

- **Decision:** 14 controls: `polar.petals [lens 0…3, direction −1…1]`, `polar.amplitude [lens 0…3, direction
  −1…1]`, `polar.twist [lens 0…3, direction −1…1]` (the level format's 4 lenses; the play refuses a lens its level
  lacks as `unknownControl`, a dial that cannot turn as `fixedDial`, direction 0 as `badDirection`), each mapped to
  `step(control: "lens<i>.<dial>", …)`, then the shared tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100,
  hints: true)` (11 ids). Refusals `r03-g09.<reason raw value>` and the session's `r03-g09.locked`, `.not-whole`,
  `.watching`, `.no-solution`, `.watch-end`.

## D7 Digest

- **Decision:** domain "r03-g09.polar-waveglass.v2" through the shared `PuzzleSession.writeDigest`: level id, play
  fingerprint, aided flag, progress digest, kept solutions; nothing else (no tick, no presentation).

## D8 Largest save

- **Decision:** the shared 65,536 holds (spec Session 2026-12-22 Q5). Bound: 100 levels, each kept solution its full
  budget in its level's longest control name with direction −1 and two-digit ticks where they occur, then the commit:
  52,775 bytes of kept solutions (planning count), plus the progress of 100 solved levels (about 2 KB) and one play.
  The host test builds the largest honest save (each witness, then +1/−1 pairs on an adjustable dial to fill the even
  part of the slack, an odd remainder through an odd ring when the level has one), measures it exactly, asserts
  ≤ 65,536, and measures save plus restore (asserted locally only).
- **Measured (implement round 1, 2026-12-22; `PROBE worst-case-save`, run-check polar-host-pinned):** the honest padded
  save keeps 825 actions (465 witness steps, the even slack as +1/−1 pairs, 20 of the 40 odd-slack levels spending the
  odd step once round a 3-entry dial, 100 commits): 49,587 bytes of kept solutions, 51,747 bytes in all; the exact
  kept-bound with real tick widths and array brackets is 52,776 bytes (the planning count 52,775 missed one bracket).
  Save plus restore took 60.0 ms on the host. It fits the shared 65,536.

## D9 Privacy audit

- **Decision:** `CoreTests/PolarWaveglassPrivacyAuditTests.swift` calls `SourcePrivacyAudit.scan(directory:)` on
  `PolarWaveglass/Core`, `Scene` and `Experience` (through `#filePath`): 0 findings; a seeded source string built at
  run time must fail.

## D10 Offline completion, proof states and stills

- **Decision:** a host test plays the 100 witnesses through the core (`level.open n`, each witness move as
  `polar.<dial> [lens, direction]`, then `play.commit`): 100 solved and kept, 100 reconcile.
- **US1 states** (spec Session 2026-12-22 Q3): the fourteen named step lists of the spec, each outcome kind asserted
  before saving; the stray-crest case found by R03-G09-07's `firstStray` scan, printed as `PROBE stray-case`.
- **Stills** (spec Session 2026-12-22 Q2): the R03-G09-05 lit drawing at the highest tier, the authored first view,
  390 × 844, frame time 0, no selection, no celebration, clues off: pw-081 after its first 3 witness steps, before the
  save and after the restore; and the last watching step of pw-041's kept witness solution against its solved witness
  frame drawn directly. Byte-equal pairs; `docs/apps/polar-waveglass/stills-persistence/<runtime>/` with
  `SHA256SUMS`; across runtimes within 2/255.
