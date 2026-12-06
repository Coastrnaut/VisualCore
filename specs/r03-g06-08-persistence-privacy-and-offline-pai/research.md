# Research: R03-G06-08 — Gradient Locksmith persistence, privacy and offline paid completion

Every decision starts from the recommended option and the existing project pattern (R03-G05-08 Color Alchemy Spires,
the thin form of the puzzle family). Public APIs were read in code on 2026-12-06.

## §0 Public APIs checked in code (read-only, 2026-12-06)

- `GradientLocksmithPlay`: `init(level:)`, `apply(_:) -> Result<GradientLocksmithState, ActionRejected>`,
  `judgement`, `static committedStatus(level:offsets:movesSpent:) -> LockStatus` (already static since R03-G06-01);
  history in a private `SnapshotHistory<Snapshot>`.
- `GradientLocksmithState(levelFingerprint:offsets:movesSpent:lastTick:status:)`, `fingerprint` (no tick);
  `LockStatus.canonicalText` (internal) with the six forms of the spec.
- `GradientLocksmithAction`: `turn(wheel:direction:control:tick:)`, `undo/redo/restart/commit(control:tick:)`,
  `tick`, `control`, `controlID(wheel:)` ("wheel.<w>"), internal `canonicalControl`; `Codable` (synthesized).
- `LockRejectReason` raw values: `levelEnded`, `staleTick`, `unknownControl`, `fixedWheel`, `gearedWheel`,
  `badDirection`, `budgetExhausted`, `nothingToUndo`, `nothingToRedo`.
- `GradientLocksmithLevel`: `id`, `fingerprint`, `wheels` (`LockWheel` with `kind` fixed/free/geared, `start`,
  `driver`, `hues`), `startOffsets`, `budget`, `certifiedImpossible`, `pins`, `drives: DriveTree` and
  `sectors` (S, the ring size every wheel shares).
- `DriveTree` (VisualCoreMath): `root(of:)`, `sign(of:)` (relative to the root), `turned(_:node:by:moduli:)`.
- `LockCurriculum.load() throws(LockCurriculumError)`, `entries: [LockCurriculumEntry]` with `level` and the witness
  `turns` (`[[wheel, direction]]`); `LockCurriculumError: ReasonCodedError`.
- `LockProgress` (`LevelProgress<LockLevelRules>`, R03-G06-07): schema 1, `last`, `decode`, `digest`.
- The five earlier games' `<Game>CatalogCache` enums in their `Scene/<Game>Save.swift` (research D1).

## D1 What is shared, and what is lifted

- **Copy check.** The round-three detector (eight normalised lines, comments and braces ignored; and the
  identifier-abstracted mode) over the five earlier games' `Save`, `ExperienceCore`, `Solutions` and play files finds:
  - **The catalog cache** (`Spires`, `Archipelago`, `Prism`, `Ripple`, `Helix`): a `static let` `Result` built by a
    `do throws(E) { .success(try X.load()) } catch { .failure(error) }` closure, a `catalog()` that unpacks it with a
    `switch`, and a `level(_:in:)` loop over `catalog.entries where entry.level.id == id`. Logic, five copies;
    Gradient Locksmith would be the sixth → **L1**.
  - Declarations and shapes, not copies: the code-prefix enum and refusal typealias, the `PuzzleSessionGame`
    typealiases, the one-line delegations (`freshPlay`, `restoredPlay`, `state(of:)`, `level(of:)`, `verifies`,
    `reconcile`, `movesSpent`, `fingerprint`), the `perform` and `end(of:)` case tables, the `TraceableAction`
    `traceKind` and `renumbered(tick:)` case tables, the closure arguments of `KeptSolutions.verifies` and
    `reconcile`, and the `PuzzleExperienceCore` constants (as accepted at R03-G05-08 and R03-G06-07).
  - The older experience cores of Archipelago, Prism and Ripple share long spans in identifier mode only because they
    are the pre-L1 form of R03-G05-08's `PuzzleExperienceCore`; Locksmith follows Spires' thin form and copies none of
    them.
  - Play-file spans (snapshot undo and redo, validation order) are the R03-G06-01 rules, already on the shared
    `SnapshotHistory`; not in this feature's scope.
- **Decision L1:** `BundledCatalogCache<Catalog: Sendable, Failure: Error>` in VisualCoreSimulation, a `Sendable`
  struct: `init(load: () throws(Failure) -> Catalog)` runs the load once and keeps the `Result`;
  `catalog() throws(Failure) -> Catalog` returns it or rethrows the same error on every call; and
  `static func level<Entry, Level>(_ id: String, in entries: [Entry], level: (Entry) -> Level,
  id: (Level) -> String) -> Level?` (the first entry whose level has the id, else nil). Each game keeps its internal
  `<Game>CatalogCache` enum with its members, now `private static let loaded = BundledCatalogCache(load: …)` and
  one-line delegations, so every call site and every byte stays the same.
- **Rationale:** six copies of one load-once rule is the drift the 2026-12-03 ruling forbids; the cache is pure and
  generic.
- **Alternatives rejected:** a protocol default on `PuzzleGame` (a `static let` cannot live in a protocol extension);
  lifting the `perform` table (a seven-line case map over each game's own reasons is a shape); leaving the copies (the
  converge copy check would append the same task).

## D2 Locksmith's trace and kept solutions

- **Decision:** `GradientLocksmithAction: TraceableAction` — `turn` → `.move`, `undo` → `.undo`, `redo` → `.redo`,
  `restart` → `.restart`, `commit` → `.commit`; `renumbered(tick:)` keeps wheel, direction and control and replaces
  the tick; `static func commit(tick:)` returns `.commit(control: "commit", tick:)` (the enum case has a control, so
  the requirement is a static function, not the case). `LockKeptSolution`, `LockTrace` typealiases;
  `LockSolutions.verifies(_:level:)` and `reconcile(_:catalog:)` over `KeptSolutions`.
- **Alternatives rejected:** dropping the control from stored actions (the action's `Codable` form is the contract,
  and the play refuses a non-canonical control, so a stored action is checked by the play itself).

## D3 Play restore

- **Decision:** `GradientLocksmithPlay.restoreCheck(level:state:) -> PlayRestoreCheck`:
  1. `invalidPlay` unless the level fingerprint matches, there is one offset per wheel, and every offset is in
     0 … S − 1 (S = `level.sectors`).
  2. `invalidPlay` when a fixed wheel's offset differs from its start, or a geared wheel g with root r =
     `drives.root(of: g)` breaks offset_g = (start_g + `drives.sign(of: g)` · (offset_r − start_r)) mod S, reduced
     non-negative (clarification Q1).
  3. `invalidPlay` unless 0 ≤ moves spent ≤ budget and last tick ≥ 0.
  4. `valid` when the status is `playing`; else `valid` exactly when it equals `committedStatus(level:offsets:
     movesSpent:)`, otherwise `statusMismatch`.

  `init?(level:restoring:)` is nil unless `valid`; it starts a play at that state with an empty `SnapshotHistory`.
  `LockStatus(canonicalText:)` is the exact inverse of `canonicalText` (integers by `CurriculumText.canonicalInteger`;
  `blocked pinUnmet`/`conflict` with two integers; `failed` with a `LockFailure` raw value).
- **Rationale:** the closed form is what every turn of the root does to its followers, so it accepts exactly the
  reachable settings without a search.
- **Alternatives rejected:** replaying from the start (the history is not saved); checking each link against its
  direct driver (the same set by induction, a second formula).

## D4 Save form and canonical JSON

- **Decision:** `GradientLocksmithGame: PuzzleSessionGame` with `playKeys` = aided, lastTick, movesSpent, offsets,
  status; `playObject` writes `offsets` as the wheel offsets in wheel order; `state(from:level:)` parses integers by
  `StrictJSON.integer` and `PuzzleSaveParts.integers` (mistyped → `damaged`), the status text (unknown → `invalidPlay`),
  then `PuzzleSaveRefusal.check(restoreCheck(...))`. The envelope, key order, size limit, progress, kept and settings
  checks are `PuzzleSave`'s.

## D5 Migration 1 → 2

- **Decision:** `PuzzleSave.migrateOneToTwo`, unchanged: the progress's `last` (or "gl-001") at its start offsets,
  0 moves, tick 0, `playing`, not aided, standard settings, no kept solutions; a progress failing `LockProgress.decode`
  fails the step. The schema 1 example for the app registry is R03-G06-10's (clarification Q4).

## D6 Controls, hint ladder and refusals

- **Decision:** 12 controls (corrected at implement from "13"; the list always named 12): `lock.turn [wheel 0…5,
  direction −1…1]` (the level format's maxima; the play refuses a wheel its level lacks, a fixed or geared wheel, and
  direction 0 as `badDirection`), then the shared tail: `play.undo`, `play.redo`, `play.restart`, `play.commit`,
  `level.open [1…100]`, `hint.next`, `watch.start [1…100]`, `watch.step`, `watch.stop`, `settings.tutorial [0…1]`,
  `settings.clues [0…2]`. `playAction` builds each action with its canonical control id
  (`GradientLocksmithAction.controlID(wheel:)`, "undo", …). The ladder, the aided flag and the refusals are
  `PuzzleSession`'s; the play's refusals are `r03-g06.<LockRejectReason raw value>`.
- **Alternatives rejected:** two controls `lock.forward`/`lock.backward` (doubles the list for one sign); per-wheel
  ids `wheel.<w>.turn` (the core contract wants a fixed list).

## D7 Digest

- **Decision:** `PuzzleSession.writeDigest(domain:into:)` with the domain `r03-g06.gradient-locksmith.v2`: the level
  id, the play fingerprint, the aided flag, the progress digest and the kept solutions. Never the settings, the ladder
  level, watching, the trace, the dropped count, the quality tier or any presentation.

## D8 Largest save

- **Decision:** the bound case is 100 levels solved, each kept solution using its level's full budget (740 turns in
  all, plus 100 commits), every turn at its longest form (`{"turn":{"control":"wheel.5","direction":-1,"tick":14,
  "wheel":5}}`, 65 bytes). A plan-time estimate gives about 59 KB with the progress (all ids solved and unaided, all
  cards seen) and the largest play, under the 65,536-byte limit with about 10 % to spare. The host test builds the
  largest honest save (each level's witness, then turn pairs +1/−1 on its first free wheel to fill the budget's slack,
  keeping the solve), measures it exactly, checks it against the limit and measures save plus restore (asserted only
  locally, not on CI).
- **Fallback (only if the measured bound exceeds the limit):** none is needed at the estimate; were it to exceed,
  the feature is blocked rather than the shared limit raised (the limit is the shared store's).

## D9 Privacy audit

- **Decision:** `CoreTests/GradientLocksmithPrivacyAuditTests.swift` calls `SourcePrivacyAudit.scan(directory:)` on
  `GradientLocksmith/Core`, `Scene` and `Experience` (found through `#filePath`): 0 findings; a seeded source string
  built by concatenation must fail. No denylist copy lives in the game.

## D10 Offline completion, proof states and stills

- **Decision:** a host test plays the 100 catalog witnesses through the core: for each level it opens the level,
  sends each witness pair as `lock.turn [wheel, direction]`, then `play.commit`; it checks that all 100 are solved and
  kept, that all 100 reconcile, and the save's size. It reads only bundled resources.
- **US1 states** (clarification Q3): fresh gl-001; gl-081 after 3 witness turns; gl-041 after its first witness turn
  (wheel 1 drags geared wheel 2); gl-002 after its first witness turn (direction −1); gl-082 after 5 witness turns;
  gl-001 five turns of wheel 1 by −1 then commit (`failed noMovesLeft`); gl-001 one turn by −1 then commit (`blocked
  pinUnmet 0 0`); the conflict state found by the clarified rule; gl-021's witness then commit (solved); all 100
  solved; aided (hint.next three times on gl-021, then its witness); settings changed (tutorial off, clues on).
- **Stills:** the simulator suite renders two pairs through the R03-G06-05 lit drawing at the highest tier, the
  authored first view, 390 × 844, beat 0, no selection or preview, celebration 0, clues off:
  - gl-081 after its first 3 witness turns, before the save and after the restore;
  - the last watching step of gl-041's kept witness solution, against its solved witness frame drawn directly.

  Both pairs must be byte-equal; they are stored under `docs/apps/gradient-locksmith/stills-persistence/<runtime>/`
  with SHA256SUMS and compared across runtimes within 2/255.
