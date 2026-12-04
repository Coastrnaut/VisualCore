# Research: R03-G04-08 — Harmonic Archipelago: Persistence, privacy and offline paid completion

**Date**: 2026-12-04 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-04)

- `ExperienceCore` (VisualCoreExperience): `migrations`, `controls`, `prepare(seed:)`, `update(step:)`,
  `apply(_:) -> ActionResult`, `reset()`, `writeDigest(into:)`, `snapshotPayload()`, `restore(payload:seed:)`,
  `outcome`, `qualityTiers`, `setQualityTier(_:)`; `ExperienceConformance.run`; `ExperienceInput.validate`.
  `MigrationChain` (VisualCorePersistence), `SavedStateStore`, `DigestBuilder` (VisualCoreExperience).
- Shared persistence (R03-G02-08, R03-G03-08): `TraceableAction`, `TraceKind`, `ActionTrace<Action>`,
  `KeptSolution<Action>`, `KeptSolutions` (`maxActions` 64, `keeps`, `reconcile`, `merge(_:into:)`),
  `SolutionWatch<Action>`, `PuzzleWatching<Action, Play>` (VisualCoreSimulation); `StrictJSON` (VisualCorePersistence);
  `PuzzleCodePrefix`, `PuzzleSaveRefusal<Game>`, `PuzzleRuleCode<Game>`, `PuzzleSaveParts` (`object`, `keptList`,
  `keptEntries`, `screenKept`, `integers`, `actionText`, `settings`, each with `codes: G.Type`),
  `DigestBuilder.addKept`, `GuideSettings.jsonObject` (VisualCoreExperience); `SourcePrivacyAudit`
  (VisualCoreTestSupport).
- `HarmonicArchipelagoPlay(level:)`, `static start(of:)`, `apply(_:) -> Result<ArchipelagoStatus, ActionRejected>`;
  no restoring initializer; private undo and redo stacks; an internal commit judgement (`committedStatus()`).
  `HarmonicArchipelagoState(levelFingerprint:settings:movesSpent:lastTick:status:)` is public and `Equatable`, not
  `Codable`; `fingerprint` excludes `lastTick`. `ArchipelagoStatus.canonicalText` is public (`playing`, `solved`,
  `blocked missedStone b s`, `blocked touchedVolume b v`, `blocked crossing f s`, `failed noMovesLeft|impossible`);
  it has no parser. `ArchipelagoSettings(modes:steps:)` is `Codable`. `HarmonicArchipelagoAction` is synthesized
  `Codable` with eight cases; `ArchipelagoRejection` has eleven raw values.
- The catalog (2026-12-04): 100 levels, 2 … 6 islands, 1 … 5 bridges, 1 … 4 modes and 1 … 4 steps per island,
  budgets 5 … 14 (769 in all), `fewestMoves` 1 … 8, no `certifiedImpossible` level. The level format allows 2 … 8
  islands, 1 … 6 modes and 1, 4, 8 or 16 steps.
- Named levels: ha-001 (2 islands, budget 7, fewest 2), ha-041 (4 islands, 3 bridges, budget 9, fewest 4), ha-081
  (6 islands, 5 bridges, budget 10, fewest 8), ha-100 (budget 13).
- `ArchipelagoProgress` = `LevelProgress<ArchipelagoLevelRules>` (schema 1, `last`, `encoded()`, `digest`, typed
  `decode`); `HintLadder`; `HarmonicArchipelagoReplay.tuneActions(for:)` and `setActions(_:witness:)`;
  `ArchipelagoWitness(target:tunes:fewestMoves:solvingSettings:work:)`; `ArchipelagoCurriculum.load()`.
- Identical private copies in two or three games (2026-12-04): `whole(_:)` and `wholeLimit` 2³¹ (Ripple, Prism;
  Helix uses |v| < 9·10¹⁵), `refuse(_:)` (all three), `solvedCode`/`failedCode` (all three), `progressObject` (all
  three), `progressValue` through `StrictJSON.canonical` (Ripple, Prism; Helix re-serialises with sorted keys only),
  the kept entry's structural `isValid` (Ripple, Prism with `KeptSolutions.maxActions`; Helix with its own constant),
  the control tail `play.undo` … `settings.clues` (all three; Helix has no `hint.next`) and the `settings.tutorial` /
  `settings.clues` update (all three).
- HarmonicArchipelagoScene has VisualCoreExperience, VisualCoreSimulation and VisualCoreDiagnostics; it lacks
  VisualCorePersistence. HarmonicArchipelagoCoreTests lack VisualCoreTestSupport and VisualCoreExperience.

## D1 What is shared, and what is lifted

- **Decision:** everything the first three games share is reused; the identical copies of §0 are lifted, additions
  only:
  - `PuzzleSaveParts` gains `progressObject(_:)` (the object parsed from the progress's canonical bytes),
    `progressValue(_:codes:)` (through `StrictJSON.canonical`, `damaged` on any failure) and
    `keptIsValid(_:progress:known:)` (level solved and known, 1 … `KeptSolutions.maxActions` actions, moves ≥ 0).
  - New `PuzzleCoreParts` (VisualCoreExperience): `wholeLimit` (2³¹), `whole(_:)`, `refuse(_:)`, `solvedCode`
    ("level-solved"), `failedCode` ("level-failed"), `tailControls(levelNumbers:hints:)` (the ten or nine shared
    controls in today's order) and `applyGuideSetting(control:value:to:)` (true when it handled the control).
- **Adoption:** Prism and Ripple replace their copies with the lifted pieces; Helix adopts `progressObject`,
  `refuse`, the outcome codes, `tailControls(…, hints: false)` and `applyGuideSetting`, and keeps its own `whole`,
  `progressValue` and `isValid` (their behaviour differs, so lifting them would change its bytes or limits). Every
  game's public static constants stay as aliases of the shared values, so no public API is removed.
- **Alternatives:** a generic `PuzzleSession<Action, Play>` core (it would move every game's public properties and
  digest order; a larger, riskier change than this feature needs); copying Prism's files (forbidden by the ruling).

## D2 Archipelago's trace and kept solutions

- **Decision:** `extension HarmonicArchipelagoAction: TraceableAction`: the four tunes and sets are `.move`; `undo`,
  `redo`, `restart` and `commit` map to their own kinds. `renumbered(tick:)` rebuilds the case at the new tick, and
  `commit(tick:)` is the enum case. Typealiases: `ArchipelagoKeptSolution = KeptSolution<HarmonicArchipelagoAction>`
  and `ArchipelagoTrace = ActionTrace<HarmonicArchipelagoAction>`. `ArchipelagoSolutions.verifies(_:level:)` replays a
  solution on a fresh play: the level id matches, 1 … 64 actions, every action accepted, ending `.solved`, and the
  moves equal to the stated moves. `ArchipelagoSolutions.reconcile(_:catalog:)` forwards to `KeptSolutions.reconcile`.
- **Alternatives:** a trace of its own (the ruling forbids a copy); saving the witness target (it loses the player's
  path, clarification 4).

## D3 Play restore

- **Decision:** `HarmonicArchipelagoPlay.restoreCheck(level:state:) -> ArchipelagoRestoreCheck` (`valid`,
  `invalidPlay`, `statusMismatch`) and `init?(level:restoring:)`, nil unless the check is `valid`:
  - the level fingerprint matches;
  - one mode index and one phase step per island, each in 0 … modes − 1 and 0 … steps − 1 (a fixed control at 0);
  - 0 ≤ movesSpent ≤ budget; lastTick ≥ 0;
  - the status is valid by clarification 2: `playing` always; otherwise exactly what the internal commit judgement at
    those settings and moves gives (`invalidPlay` comes before `statusMismatch`).

  The undo and redo stacks start empty. The commit judgement is reused, not copied. `ArchipelagoStatus(canonicalText:)`
  is the exact inverse of `canonicalText` (decimal integers, no sign, no leading zero); any other string is nil.
- **Alternatives:** replaying an action log (unbounded); trusting the stored status (counterexample 1).

## D4 Save form and canonical JSON

- **Decision:** clarification 1's object, written with `StrictJSON.canonical` from plain dictionaries:
  - `play` holds `aided`, `lastTick`, `modes`, `movesSpent`, `status` and `steps`;
  - the progress is embedded through `PuzzleSaveParts.progressObject`;
  - each kept action is the action's own sorted-key JSON (`PuzzleSaveParts.keptList`).

  Decode order (Prism's): size, object, keys, level, progress, open, play, kept entries, settings, kept screening.
  Refusals are `PuzzleSaveRefusal<ArchipelagoCodes>` (`r03-g04.save.<case>`). A non-string status is `damaged`; a
  string that is not a canonical status text is `invalidPlay`.
- **Alternatives:** `JSONEncoder` for the whole save (nested key order is not a contract); binary (not auditable).

## D5 Migration 1 → 2

- **Decision:** clarification 3. The step receives the R03-G04-07 progress object and returns `{"kept": [], "level":
  last ?? "ha-001", "play": <that level's start>, "progress": <unchanged>, "settings": {"clues": "system",
  "tutorial": true}}`. A progress that fails `ArchipelagoProgress.decode` fails the step (corrupt save; the shell
  offers Reset).

## D6 Controls, hint ladder and refusals

- **Decision:** 15 controls:
  - `island.tuneMode [island 0…7, by −1…1]`, `island.tunePhase [island 0…7, by −1…1]`,
    `island.setMode [island 0…7, index 0…5]`, `island.setPhase [island 0…7, step 0…15]` (the level format's maxima,
    so any valid level is reachable; the play refuses values its level lacks);
  - then `PuzzleCoreParts.tailControls(levelNumbers: 1…100, hints: true)`: `play.undo`, `play.redo`, `play.restart`,
    `play.commit`, `level.open [1…100]`, `hint.next`, `watch.start [1…100]`, `watch.step`, `watch.stop`,
    `settings.tutorial [0…1]`, `settings.clues [0…2]`.

  The ladder, the aided flag and the refusals behave as in clarification 5. Rule refusals go through
  `PuzzleRuleCode<ArchipelagoCodes>` (`r03-g04.…`); the play's own are `r03-g04.<ArchipelagoRejection raw value>`.
- **Alternatives:** the catalog maxima for the ranges (a later level could need a control change); the interaction's
  per-island ids `island.<n>.mode` (a control per island; the core contract wants a fixed list).

## D7 Digest

- **Decision:** domain `r03-g04.harmonic-archipelago.v2`, then the level id, the play fingerprint, the aided flag,
  the progress digest and `addKept` (count, then each one's level, moves, action count and each action's JSON). It
  never covers the settings, the ladder level, watching, the trace, the dropped count or the quality tier.

## D8 Privacy audit

- **Decision:** `CoreTests/HarmonicArchipelagoPrivacyAuditTests.swift` calls `SourcePrivacyAudit.scan(directory:)` on
  `HarmonicArchipelago/Core`, `Scene` and `Experience` (found through `#filePath`): 0 findings. A seeded source string
  built by concatenation must fail. No denylist copy lives in the game.

## D9 Offline completion and stills

- **Decision:** a host test plays the 100 catalog witnesses through the core: for each level it opens the level and
  sends `HarmonicArchipelagoReplay.tuneActions` of the entry's witness as `island.tuneMode` / `island.tunePhase` and
  `play.commit`. It checks that all 100 are solved and kept, that all 100 reconcile, and the largest save's size. It
  reads only bundled resources.
- **Stills:** the simulator suite renders two pairs, each through the R03-G04-05 lit drawing at tier 0, the framing
  camera, membrane tick 0, with no selection and clues off. Both pairs must be equal byte for byte:
  - ha-081 mid-level (its first two witness tunes), before the save and after the restore;
  - the last watching step of ha-041's kept solution, against its solved witness frame.

  They are stored under `docs/apps/harmonic-archipelago/stills-persistence/<runtime>/` with SHA256SUMS.

## D10 Largest save

- **Decision:** the bound case is 100 levels solved, each kept solution using its level's full budget (769 moves in
  all, plus 100 commits), every action written at its longest form. A plan-time computation of the kept list alone
  gives 41,065 bytes; with the progress (all ids solved and unaided, all 8 cards seen) and the play, the save stays
  about 45 KB, under the 65,536-byte limit. The host test builds this save from honest traces (repeated sets, then
  the commit), measures it, and measures save plus restore; the timing is asserted only locally, not on CI.
