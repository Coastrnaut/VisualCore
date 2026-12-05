# Research: R03-G05-08 — Color Alchemy Spires: Persistence, privacy and offline paid completion

**Date**: 2026-12-05 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-05)

- `ExperienceCore` (VisualCoreExperience): `migrations`, `controls`, `prepare(seed:)`, `update(step:)`,
  `apply(_:) -> ActionResult`, `reset()`, `writeDigest(into:)`, `snapshotPayload()`, `restore(payload:seed:)`,
  `outcome`, `qualityTiers`, `setQualityTier(_:)`; `ExperienceConformance.run`.
- The shared puzzle family: `PuzzleGame` (codes, rules, action, level, catalog, play, state, `playKeys`,
  `loadCatalog`, `level(_:in:)`, `playObject`, `state(from:level:)`, `freshPlay`, `restoredPlay`, `state(of:)`,
  `level(of:)`, `verifies`, `reconcile`), `PuzzleSave<Game>` (schema 2, 65,536 bytes, strict and reconciling decode,
  `migrateOneToTwo`, `migrations`), `PuzzleSessionGame` (+ `perform`, `end(of:)`, `movesSpent`, `fingerprint`) and
  `PuzzleSession<Game>` (`opening`, `apply(_:controls:playAction:)`, `restore(payload:)`, `writeDigest(domain:into:)`,
  `shown`, `save`, `outcome`, watching, the hint ladder and the aided flag), `PuzzleCoreParts` (`wholeLimit`,
  `solvedCode`, `failedCode`, `tailControls(levelNumbers:hints:)`), `PuzzleSaveParts`, `PuzzleSaveRefusal`,
  `PuzzleRuleCode`, `PuzzleCodePrefix` (VisualCoreExperience); `KeptSolution`, `KeptSolutions` (`maxActions` 64,
  `reconcile(_:verifies:)`, `merge`), `ActionTrace`, `TraceableAction`, `PuzzleWatching`, `SolutionWatch`
  (VisualCoreSimulation); `StrictJSON` (VisualCorePersistence); `SourcePrivacyAudit` (VisualCoreTestSupport).
- `ColorAlchemySpiresPlay(level:)` and `apply(_:) -> Result<ColorAlchemySpiresState, ActionRejected>`; private undo
  and redo stacks; a private commit judgement `committedStatus()` reading `state.stacks` and `state.movesSpent`.
  `ColorAlchemySpiresState(levelFingerprint:stacks:trayLeft:movesSpent:lastTick:status:)` is public, `Equatable`, not
  `Codable`; `fingerprint` excludes `lastTick`. `SpireStatus.canonicalText` is public (`playing`, `solved`, `blocked
  hue b`, `blocked conflict f s h`, `failed noMovesLeft|impossible`); there is no parser. `SpireStacks(cells:)` is
  `Codable`. `ColorAlchemySpiresField.trayLeft(_:stacks:)` derives the tray. `ColorAlchemySpiresAction` is synthesized
  `Codable` with six cases; `SpireRejectReason` has twelve raw values.
- The catalog (2026-12-05): 100 levels "cas-001" … "cas-100"; 2 … 4 rows and columns (6 … 16 cells); heights 1 (60
  levels) or 2 (40 levels, from cas-061); budgets 5 … 13 (648 in all); witnesses of 1 … 11 moves with 2 … 4 moves of
  slack, each move `[cell, kind]` with kind −1 a lift (92 witnesses lift at least once); no certified-impossible
  level. The level format allows 2 … 6 rows and columns (36 cells), heights 1 … 3 and 1 … 6 tray kinds.
- Named levels: cas-001 (2×3, height 1, budget 5, witness 1 place), cas-041 (3×4 with two fixed spires and two
  rocks, budget 7, witness 2 lifts then 2 places), cas-081 (4×4, height 2, three rocks and one fixed spire, budget 8,
  witness 6 moves starting with a lift).
- `SpireProgress` = `LevelProgress<SpireLevelRules>` (schema 1, `last`, `encoded()`, `digest`, typed `decode`);
  `HintLadder`; `SpireGuideFeedback` (hint texts); `ColorAlchemySpiresCurriculum.load()` with `entries[i].level` and
  `entries[i].moves`.
- Copies across the three `PuzzleSession` games (Prism Symphony, Ripple Clockwork, Harmonic Archipelago), checked by a
  normalised diff on 2026-12-05:
  - the experience core files are about 115 … 131 non-comment lines each, of which only the digest domain, the
    game-specific controls and ranges, `playAction` and two catalog failure texts differ; every read-only view,
    `migrations`, `schemaVersion`, `prepare`, `update`, `qualityTiers`, `setQualityTier`, `apply`, `reset`, `outcome`,
    `writeDigest`, `snapshotPayload` and `restore` are the same lines;
  - the `<Game>Solutions.verifies` body (id, 1 … 64 actions, a fresh play accepting every action, ending solved with
    the stated moves) and the `reconcile` body (a level map from the catalog, then `KeptSolutions.reconcile`) are the
    same lines in all three, and the `PuzzleGame` members `verifies`, `reconcile`, `state(of:)`, `level(of:)` and
    `level(_:in:)` only forward;
  - the restore verdict enum (`valid`, `invalidPlay`, `statusMismatch`) exists three times (`PrismRestoreCheck`,
    `RippleClockworkPlay.RestoreCheck`, `ArchipelagoRestoreCheck`), and each game's `state(from:level:)` ends in the
    same three-way switch onto the refusal.
- `ColorAlchemySpiresScene` has VisualCoreExperience, VisualCoreSimulation (from R03-G05-07) and
  VisualCoreDiagnostics; it lacks VisualCorePersistence. `ColorAlchemySpiresCoreTests` lack VisualCoreTestSupport.

## D1 What is shared, and what is lifted

- **Decision:** reuse the whole puzzle family unchanged, and lift the three copies of §0 that Spires would make a
  fourth time (owner ruling of 2026-12-03), additions only:
  - **L1 `PuzzleExperienceCore`** (new protocol, VisualCoreExperience): a refinement of `ExperienceCore` for a core
    that wraps a `PuzzleSession<Game>`. Requirements: `associatedtype Game: PuzzleSessionGame`; `var session:
    PuzzleSession<Game> { get set }`; `init(session:)`; `static var digestDomain: String`; `static var gameControls:
    [ExperienceControl]` (the game's own controls, before the shared tail); `static func playAction(_:_:tick:) ->
    Game.Action?`; `static var displayName: String` and `static var firstLevelID: String` (the two catalog failure
    texts). Default implementations in a public extension: `controls` (`gameControls +
    PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`), `migrations`, `prepare(seed:)` (cancellation
    check, `Game.loadCatalog()`, the catalog error's reason code, `opening`), `update(step:)`, `apply`, `reset`
    (replaces only `session` with the opening session, so the tier is untouched), `outcome`, `writeDigest`,
    `snapshotPayload`, `restore(payload:seed:)`, and the read-only views (`levelID`, `play`, `progress`, `kept`,
    `settings`, `aided`, `ladder`, `watchState`, `shown`, `dropped`, `save`, `playState`, `hintLevel`,
    `watchPosition`, `watchText`, `keptSolution(level:)`).
    Each game keeps `qualityTier` (`public private(set)`), `qualityTiers` and `setQualityTier(_:)`: a settable
    protocol requirement would make the tier publicly settable and bypass its clamp (analysis amendment A1).
  - **L2 kept-solution replay** (VisualCoreSimulation, `KeptSolutions` additions):
    `verifies(_:levelID:fresh:apply:solvedMoves:)` (the id, 1 … `maxActions` actions, every action accepted by
    `apply`, then `solvedMoves` equal to the stated moves) and `reconcile(_:levels:verifies:)` (a level map built in
    catalog order, first id wins, then the existing `reconcile(_:verifies:)`).
  - **L3 `PlayRestoreCheck`** (new enum, VisualCoreSimulation: `valid`, `invalidPlay`, `statusMismatch`) and
    `PuzzleSaveRefusal.check(_:)` (VisualCoreExperience: throws `invalidPlay` or `statusMismatch`, returns for
    `valid`).
- **Adoption:** Prism Symphony, Ripple Clockwork and Harmonic Archipelago conform their experience cores to
  `PuzzleExperienceCore` and delete the defaulted members; their `<Game>Solutions.verifies` and `reconcile` forward to
  L2; their restore enums become typealiases of `PlayRestoreCheck` (`ArchipelagoRestoreCheck`, `PrismRestoreCheck`,
  `RippleClockworkPlay.RestoreCheck`), and their `state(from:level:)` switches call `check`. Every public name stays
  (as a typealias or a default implementation); every save byte, digest, refusal code, control list and test stays.
  Harmonic Helix keeps its own core (no `PuzzleSession`, R03-G04-08 amendment I3) and is not touched.
- **Prepare text:** the defaulted `prepare` builds the two failure messages from `displayName` and `firstLevelID`
  ("<name> catalog: <error>", "<name> catalog has no level <id>") — the exact texts the three games write today; the
  failure codes (`error.reasonCode`, "<prefix>.catalog") are unchanged.
- **Alternatives:** copying Archipelago's files (forbidden by the ruling); a base class (the cores are value types
  under strict concurrency); a generic catalog cache (a generic type cannot hold a per-game stored static, R03-G04-08
  amendment I3, so each game keeps its few-line cache).

## D2 Spires' trace and kept solutions

- **Decision:** `extension ColorAlchemySpiresAction: TraceableAction`: `place` and `lift` are `.move`; `undo`, `redo`,
  `restart` and `commit` map to their own kinds; `renumbered(tick:)` rebuilds the case at the new tick; `commit(tick:)`
  is the enum case. Typealiases `SpireKeptSolution = KeptSolution<ColorAlchemySpiresAction>` and `SpireTrace =
  ActionTrace<ColorAlchemySpiresAction>`. `SpireSolutions.verifies(_:level:)` and `reconcile(_:catalog:)` call L2.
- **Alternatives:** a trace of its own (the ruling forbids a copy); saving the witness (clarification 5).

## D3 Play restore

- **Decision:** `ColorAlchemySpiresPlay.restoreCheck(level:state:) -> PlayRestoreCheck` and
  `init?(level:restoring:)`, nil unless `valid`. Range checks (`invalidPlay`), in order:
  - the level fingerprint matches;
  - one stack per cell; a rock's stack empty; a fixed spire's stack equal to the level's; a plinth's stack 0 …
    heights discs, each a tray kind 0 … tray count − 1;
  - for every kind, the discs of that kind on plinths at most the kind's count;
  - the stored `trayLeft` equal to `ColorAlchemySpiresField.trayLeft(level, stacks:)` (a state built by the save
    always passes, since the save derives it);
  - 0 ≤ movesSpent ≤ budget; lastTick ≥ 0.

  Then the status (clarification 2): `playing` always; otherwise exactly what the play's commit rule gives at those
  stacks and moves (`statusMismatch` otherwise). The commit rule is factored into a `static func
  committedStatus(level:stacks:movesSpent:)` that both `apply` and the check call, so it is reused, not copied. The
  undo and redo stacks start empty. `SpireStatus(canonicalText:)` is the exact inverse of `canonicalText`, parsing
  integers with the shared `CurriculumText.canonicalInteger(_:)` (decimal, no sign, no leading zero); a `hue b` with
  b outside the level's beams, or a `conflict f s h` that is not a neighbour pair of the grid with f < s and h inside
  the heights, is accepted by the parser and then fails the status check as `statusMismatch` (the judge never gives
  it).
- **Alternatives:** replaying an action log (unbounded); trusting the stored status (counterexample 1); storing the
  tray (clarification 1).

## D4 Save form and canonical JSON

- **Decision:** clarification 1's object, written with `StrictJSON.canonical` from plain dictionaries by
  `PuzzleSave`; Spires supplies the play object `{"aided", "lastTick", "movesSpent", "stacks", "status"}` with
  `stacks` an array of integer arrays in cell order (bottom to top, never sorted). Reading uses
  `PuzzleSaveParts.integers` per stack; a stack or the outer value of the wrong type is `damaged`, an unknown status
  text `invalidPlay`, then `restoreCheck`. Decode order and refusals are `PuzzleSave`'s
  (`PuzzleSaveRefusal<SpireCodes>`, `r03-g05.save.<case>`).
- **Alternatives:** `JSONEncoder` for the play (nested key order is not a contract); a flat stack string (not
  auditable, and a second parser).

## D5 Migration 1 → 2

- **Decision:** `PuzzleSave.migrateOneToTwo` unchanged (clarification 4): the R03-G05-07 progress object becomes a
  schema 2 save of the level `last` (or "cas-001") at its start stacks, 0 moves, tick 0, `playing`, not aided, the
  standard settings and no kept solutions. A progress that fails `SpireProgress.decode` fails the step.

## D6 Controls, hint ladder and refusals

- **Decision:** 13 controls: `spire.place [cell 0…35, kind 0…5]`, `spire.lift [cell 0…35]` (the level format's
  maxima, so any valid level is reachable; the play refuses cells and kinds its level lacks), then the shared tail:
  `play.undo`, `play.redo`, `play.restart`, `play.commit`, `level.open [1…100]`, `hint.next`, `watch.start [1…100]`,
  `watch.step`, `watch.stop`, `settings.tutorial [0…1]`, `settings.clues [0…2]`. The ladder, the aided flag and the
  refusals are `PuzzleSession`'s (clarifications 6 and 7). The play's refusals are `r03-g05.<SpireRejectReason raw
  value>`.
- **Alternatives:** the interaction's per-cell ids `cell.<n>.place.<k>` (a control per cell; the core contract wants a
  fixed list); one `spire.move [cell, kind −1…5]` control (a lift hidden in a kind value is not a clear contract).

## D7 Digest

- **Decision:** `PuzzleSession.writeDigest(domain:into:)` with the domain `r03-g05.color-alchemy-spires.v2`: the
  level id, the play fingerprint, the aided flag, the progress digest and the kept solutions (`addKept`). It never
  covers the settings, the ladder level, watching, the trace, the dropped count or the quality tier.

## D8 Privacy audit

- **Decision:** `CoreTests/ColorAlchemySpiresPrivacyAuditTests.swift` calls `SourcePrivacyAudit.scan(directory:)` on
  `ColorAlchemySpires/Core`, `Scene` and `Experience` (found through `#filePath`): 0 findings; a seeded source string
  built by concatenation must fail. No denylist copy lives in the game.

## D9 Offline completion and stills

- **Decision:** a host test plays the 100 catalog witnesses through the core: for each level it opens the level, sends
  each witness move as `spire.place [cell, kind]` or, for kind −1, `spire.lift [cell]`, then `play.commit`; it checks
  that all 100 are solved and kept, that all 100 reconcile, and the save's size. It reads only bundled resources.
- **Stills:** the simulator suite renders two pairs through the R03-G05-05 lit drawing at tier 0, the framing camera,
  beat 0, no selection or carry, clues off. Both pairs must be equal byte for byte:
  - cas-081 after its first 3 witness moves, before the save and after the restore;
  - the last watching step of cas-041's kept witness solution, against its solved witness frame drawn directly.

  They are stored under `docs/apps/color-alchemy-spires/stills-persistence/<runtime>/` with SHA256SUMS.

## D10 Largest save

- **Decision:** the bound case is 100 levels solved, each kept solution using its level's full budget (648 moves in
  all, plus 100 commits), every action written at its longest form (`{"place":{"cell":15,"kind":5,"tick":13}}`). A
  plan-time computation of the kept list gave 32,430 bytes (the host test computes it in code: 32,332, implement
  round 1); with the progress (all ids solved and unaided, all cards
  seen) and the largest play, the save stays below 40 KB, under the 65,536-byte limit. The host test builds the
  largest honest save (each level's witness plus as many place-then-lift pairs on a free plinth as its slack allows:
  the full budget where the slack is 2 or 4, one move less where it is 3), checks it against the computed bound,
  measures it, and measures save plus restore; the timing is asserted only locally, not on CI.
