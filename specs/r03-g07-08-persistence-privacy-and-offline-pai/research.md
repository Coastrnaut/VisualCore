# Research: R03-G07-08 — Bessel Fountain persistence, privacy and offline paid completion

Every decision below was checked read-only in the committed code on 2026-12-06. Unbuilt properties are proposals
until the implement step proves them.

## §0 Public APIs checked in code (read-only, 2026-12-06)

- `BesselFountainPlay`: `init(level:)`, `apply(_:) -> Result<BesselFountainState, ActionRejected>`, `judgement`,
  `static committedStatus(level:setting:movesSpent:) -> FountainStatus` (public, static since R03-G07-01), `static
  stepped(_:setting:slot:dial:direction:)` (the one place for mode wrap, ±L and the pump); history in a private
  `SnapshotHistory<Snapshot>`.
- `BesselFountainState(levelFingerprint:setting:movesSpent:lastTick:status:)`, `fingerprint` (no tick);
  `FountainStatus.canonicalText` (public) with the six forms `playing`, `solved`, `blocked crownUnmet <ring>`,
  `blocked lidContact <lid> <ring>`, `failed noMovesLeft`, `failed impossible`. No parser exists yet.
- `BesselFountainAction`: `step(slot:dial:direction:control:tick:)`, `undo/redo/restart/commit(control:tick:)`,
  `tick`, `control`, `controlID(slot:dial:)` ("slot.<s>.mode" / "slot.<s>.level"), internal `canonicalControl`;
  `Codable` (synthesized). `FountainDial` raw values `mode`, `level`.
- `FountainRejectReason` raw values: `levelEnded`, `staleTick`, `unknownControl`, `fixedSlot`, `modeLocked`,
  `badDirection`, `budgetExhausted`, `levelLimit`, `pumpOverrun`, `nothingToUndo`, `nothingToRedo`.
- `BesselFountainLevel`: `id`, `fingerprint`, `rings` (R), `limit` (L), `pump` (P), `slots` (`FountainSlot` with
  `kind` fixed/amplitude/full, `modes`, `mode`, `level`), `crowns`, `lids`, `budget`, `certifiedImpossible`,
  `startSetting`, `adjustableSlots`; decode guarantees Σ |start level| ≤ P (`startPump`).
- `FountainSetting(slots: [DrumTerm])`, `DrumTerm(mode:level:)` (VisualCoreMath), both `Codable` and `Hashable`.
- `FountainCurriculum.load() throws(FountainCurriculumError)`, `entries: [FountainCurriculumEntry]` with `level` and
  the witness `steps: [FountainMove]` (`slot`, `dial`, `direction`); `FountainCurriculumError: ReasonCodedError`.
- `FountainProgress` (`LevelProgress<FountainLevelRules>`, R03-G07-07): prefix "bf-", schema 1, `last`, `decode`,
  `digest`.
- `PuzzleSave<Game>.maxBytes` is a fixed `65_536` (`PuzzleSave.swift` line 95) passed to
  `PuzzleSaveParts.object(_:maxBytes:keys:codes:)`; `PuzzleGame` has no size member.
- `ExperienceSnapshot.maxBytes` = 1,048,576; `StorageQuota.maxBytes` = 16 MiB.
- `BundledCatalogCache<Catalog, Failure>` (VisualCoreSimulation, R03-G06-08) with `init(load:)`, `catalog()`,
  `static level(_:in:level:id:)`; `PlayRestoreCheck` (`valid`, `invalidPlay`, `statusMismatch`,
  `countersInRange(movesSpent:budget:lastTick:)`).

## D1 What is shared, and what is lifted

- **Copy check** (`clones_g0708.py`, windows of 6 normalised lines over every round-three game's `Save`,
  `ExperienceCore`, `Solutions` and `Play` files, by name and by identifier shape): the exact-text clones that remain
  are the `PuzzleSessionGame` forwarding members (`perform`, `end(of:)`, `movesSpent`, `fingerprint`, 6 … 36 lines),
  the `TraceableAction` conformance header and the `verifies` closure triple. Each is bound to the game's own status
  and action enums (`.solved`, `.failed`, `.commit` are cases of different types), so a shared form needs a
  per-game conformance of the same size (a status-to-`PuzzleEnd` mapping and a commit test). Decision, as at
  R03-G06-08: they stay per game. Rejected: a `PuzzleLevelPlay` protocol with defaults (moves the same switch into
  each game's conformance and adds six adoptions for no line saved).
- **L1 (new, an extension of a shared piece):** the per-game save limit. `PuzzleGame` gains `static var
  maxSaveBytes: Int { get }` with a protocol-extension default of 65,536; `PuzzleSave.maxBytes` returns
  `Game.maxSaveBytes`. The six earlier games declare nothing: their limit, `tooLarge` boundary, bytes and tests are
  unchanged. Bessel Fountain declares 131,072 (D8).
- **Reused unchanged:** `BundledCatalogCache` (Fountain's cache is a thin enum over it, as Locksmith's), the whole
  puzzle save, session, experience-core, kept-solution, watching and privacy-audit family.

## D2 Fountain's trace and kept solutions

- **Decision:** `BesselFountainAction: TraceableAction`: a step is a move; undo, redo, restart and commit are
  themselves; `renumbered(tick:)` keeps every field but the tick; `static func commit(tick:)` builds
  `.commit(control: "commit", tick:)` (the same overload Locksmith proved compiles). Typealiases `FountainKeptSolution
  = KeptSolution<BesselFountainAction>`, `FountainTrace = ActionTrace<BesselFountainAction>`; `FountainSolutions
  .verifies` and `.reconcile` over `KeptSolutions` exactly as `LockSolutions`.

## D3 Play restore (the setting check)

- **Decision:** `BesselFountainPlay.restoreCheck(level:state:) -> PlayRestoreCheck`, in this order: the level
  fingerprint equals the level's; the term count equals the slot count; for each slot in order: a fixed slot equals
  its start term, an amplitude slot has its start mode, a full slot's mode is in its `modes`, the level is in −L … L;
  Σ |level| ≤ P; `PlayRestoreCheck.countersInRange(movesSpent:budget:lastTick:)`; any failure so far is
  `invalidPlay`. Then the status through the shared `PlayRestoreCheck.status(_:playing:committed:)` (R03-G06-08
  T-030): `playing` is valid; any other status must equal `committedStatus(level:setting:movesSpent:)`, else
  `statusMismatch`. `init?(level:restoring:)` keeps the state exactly (its tick included) with
  empty undo and redo lists, nil unless `valid`. `FountainStatus(canonicalText:)` is the exact inverse of
  `canonicalText` (decimal ring and lid without sign or leading zero, `CurriculumText.canonicalInteger`); a blocked
  status whose ring or lid the level lacks parses but is a `statusMismatch` (the commit never gives it).
- **Why this is the reachable set** (spec clarification Q1): a step never changes a fixed slot or an amplitude mode,
  keeps modes in their lists and levels within ±L, and the pump refuses only raises above P; from the start (Σ ≤ P)
  every setting of the set is reached by lowering, turning modes, then raising.

## D4 Save form and canonical JSON

- **Decision:** the shared `PuzzleSave` with play keys `aided`, `lastTick`, `movesSpent`, `setting`, `status`;
  `setting` is the array of `[mode, level]` integer pairs in slot order. `BesselFountainGame.state(from:level:)`
  parses it: a value that is not an array of two-integer arrays is `damaged`; then the status text (`invalidPlay` when
  unknown), then `restoreCheck` through `PuzzleSaveRefusal.check`.

## D5 Migration 1 → 2

- **Decision:** the shared `PuzzleSave.migrateOneToTwo` (it opens `last` or `FountainLevelRules`' first id "bf-001");
  no game code, as Locksmith's implementation amendment I2 found.

## D6 Controls, hint ladder and refusals

- **Decision:** 12 controls: `fountain.step [slot 0…3, dial 0…1, direction −1…1]` (dial 0 the mode dial, 1 the level
  dial; the level format's most slots is 4; the play refuses a slot its level lacks as `unknownControl`, a fixed slot
  as `fixedSlot`, an amplitude mode dial as `modeLocked`, direction 0 as `badDirection`), then the shared tail
  `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)` (11 ids). Refusals `r03-g07.<reason raw value>`
  and the session's `r03-g07.locked`, `.not-whole`, `.watching`, `.no-solution`, `.watch-end`.

## D7 Digest

- **Decision:** domain "r03-g07.bessel-fountain.v2" through the shared `PuzzleExperienceCore` digest: level id, play
  fingerprint, aided flag, progress digest, kept solutions; nothing else.

## D8 Largest save

- **Decision:** the bound case is 100 levels solved, each kept solution using its full budget (741 steps, 100
  commits), every step at its longest form (`{"step":{"control":"slot.3.level","dial":"level","direction":-1,
  "slot":3,"tick":14}}`). A plan-time script gives 70,512 bytes for the kept solutions alone, so the save exceeds the
  shared 65,536; with the progress and play it is estimated near 73 KB. Bessel Fountain's limit is 131,072 (L1). The
  host test builds the largest honest save (each witness, then level steps +1/−1 on an adjustable slot to fill the
  slack while keeping the solve; if a pair is refused by ±L or the pump, a mode pair on a full slot or the other
  direction is used), measures it exactly, asserts it is above 65,536 and at most 131,072, and measures save plus
  restore (asserted locally only).

## D9 Privacy audit

- **Decision:** `CoreTests/BesselFountainPrivacyAuditTests.swift` calls `SourcePrivacyAudit.scan(directory:)` on
  `BesselFountain/Core`, `Scene` and `Experience` (through `#filePath`): 0 findings; a seeded source string built by
  concatenation must fail.

## D10 Offline completion, proof states and stills

- **Decision:** a host test plays the 100 witnesses through the core (`level.open n`, each witness triple as
  `fountain.step [slot, dial (mode 0, level 1), direction]`, then `play.commit`): 100 solved and kept, 100 reconcile.
- **US1 states** (spec Session Q3): fresh bf-001; bf-081 after 3 witness steps; bf-041 after 2 witness steps (the
  second a mode step); bf-002 after 1 witness step (−1); bf-084 after 4 witness steps; bf-001 −1, +1, −1, +1, −1 then
  commit (`failed noMovesLeft`); bf-001 −1 then commit (`blocked crownUnmet 3`); the lid-contact state by the
  clarified search rule (the plan's implement amendment records the level found); bf-021's witness then commit;
  all 100 solved; aided (hint.next three times on bf-021, then its witness); settings changed (tutorial off, clues
  on).
- **Stills** (spec Session Q2): the R03-G07-05 lit drawing at the highest tier, the authored first view, 390 × 844,
  frame time 0, no selection or preview, celebration factor 1 (none), clues off: bf-081 after 3 witness steps, before
  the save and after the restore; and the last watching step of bf-041's kept witness solution against its solved
  witness frame drawn directly. Byte-equal pairs; `docs/apps/bessel-fountain/stills-persistence/<runtime>/` with
  SHA256SUMS; across runtimes within 2/255.
