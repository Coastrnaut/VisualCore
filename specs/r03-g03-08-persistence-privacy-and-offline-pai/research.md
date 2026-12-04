# Research: R03-G03-08 — Prism Symphony: Persistence, privacy and offline paid completion

**Date**: 2026-12-04 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-04)

- `ExperienceCore` (VisualCoreExperience): `migrations`, `controls`, `prepare(seed:)`, `update(step:)`,
  `apply(_:) -> ActionResult`, `reset()`, `writeDigest(into:)`, `snapshotPayload()`, `restore(payload:seed:)`,
  `outcome`; `ExperienceConformance.run`. `MigrationChain` (VisualCorePersistence), `SavedStateStore`, `DigestBuilder`
  (VisualCoreDiagnostics).
- Shared persistence of R03-G02-08: `TraceableAction`, `TraceKind`, `ActionTrace<Action>`, `KeptSolution<Action>`,
  `KeptSolutions` (`maxActions` 64, `keeps`, `reconcile`), `SolutionWatch<Action>` (VisualCoreSimulation);
  `StrictJSON`, `StrictJSONFailure` (VisualCorePersistence); `PuzzleCodePrefix`, `PuzzleSaveRefusal<Game>`,
  `PuzzleRuleCode<Game>`, `GuideSettings.jsonObject` and `decode(jsonObject:)` (VisualCoreExperience);
  `SourcePrivacyAudit` (VisualCoreTestSupport).
- `PrismSymphonyPlay(level:)`, `apply(_:)`; no restoring initializer; private undo and redo stacks.
  `PrismSymphonyState(levelFingerprint:settings:movesSpent:lastTick:status:)` is public and `Equatable`, not `Codable`;
  `fingerprint` excludes `lastTick`. `PrismStatus.text` is internal: `playing`, `solved`, `blocked chord j`, `blocked
  conflict v k v k`, `failed noMovesLeft|impossible`. `PrismSymphonyAction` is synthesized `Codable`.
- The catalog has 100 levels, 3 … 9 prisms each, 1 … 6 allowed transfers per prism, budgets 6 … 14, `fewestSets`
  1 … 6 (slack ≥ 3), and no `certifiedImpossible` level. The level format allows 1 … 24 prisms and 1 … 11 transfers.
- `PrismProgress` = `LevelProgress<PrismLevelRules>` (schema 1, `last`, `encoded()`, `digest`, typed `decode`);
  `HintLadder`; `PrismGuideFeedback.hint(level:play:ladderLevel:)` (R03-G03-07).
- Named levels (catalog, 2026-12-04): ps-002 budget 7; ps-005 and ps-006 budget 6, 2 sets each; ps-023 4 prisms
  (1 fixed), budget 6; ps-041 5 prisms, 1 neighbour pair, 4 sets; ps-081 8 prisms (2 fixed), budget 11, 5 sets;
  ps-082 and ps-100 budget 14 (counterexample 2 uses ps-082).
- PrismSymphonyScene already has VisualCoreExperience and VisualCoreDiagnostics; it lacks VisualCorePersistence.
  PrismSymphonyCoreTests lack VisualCoreTestSupport.

## D1 What is shared, and what is lifted

- **Reused unchanged:** the R03-G02-08 shared pieces of §0.
- **Read-only comparison (2026-12-04):** `RippleClockworkSave.swift`, `RippleClockworkExperienceCore.swift` and
  `RippleClockworkSolutions.swift` were compared with Harmonic Helix's counterparts. In both games these parts are
  game-independent and near-identical, so Prism would copy them:
  - the size-checked top-level parse with an exact key set and the level and lock checks;
  - the kept list's encode and its decode into `KeptSolution` values;
  - the strict and reconciling screening of kept entries, in Ripple's error order (order, validity, replay, then
    `badSolution(level)`);
  - an action's sorted-key JSON text;
  - the integer-array reader;
  - the settings read with its refusal mapping;
  - the digest's kept tail (count, then per solution: level, moves, action count, action texts);
  - the keep-and-merge of a new solution into the sorted kept list;
  - the watching value (a `SolutionWatch` and the copy of the play it drives).
- **Decision — lifted (additions only):**
  - `PuzzleSaveParts` in VisualCoreExperience (new file `PuzzleSaveParts.swift`): `object(_:maxBytes:keys:)`,
    `keptList(_:)`, `keptEntries(_:)`, `screenKept(_:strict:isValid:verifies:reconcile:)`, `integers(_:)`,
    `actionText(_:)`, `settings(_:)`, and `DigestBuilder.addKept(_:)` as an extension in the same file.
    VisualCoreExperience already depends on VisualCoreSimulation, VisualCorePersistence and VisualCoreDiagnostics.
  - `KeptSolutions.merge(_:into:)` in VisualCoreSimulation's `KeptSolutions.swift`.
  - `PuzzleWatching<Action, Play>` in VisualCoreSimulation (new file `PuzzleWatching.swift`).
- **Decision — adoption:**
  - Ripple Clockwork adopts every lifted piece. Proof: its save fixtures, pinned save digests and refusal codes
    pass unchanged, and `ClockWatching` becomes a typealias of the same shape.
  - Harmonic Helix adopts the pieces whose bytes are identical (`keptEntries`, `actionText`, `settings`, `addKept`,
    `merge`). Proof: the same tests.
- **Decision — stays per game:**
  - Helix's progress embedding (`.sortedKeys` only, by design, for slash escaping);
  - each game's whole-number limit (Ripple 2³¹, Helix 9e15);
  - the digest head (domain, level, fingerprint, and `aided` where present);
  - the play object and its restore check;
  - the catalog cache's stored statics (generic types cannot hold them);
  - the control lists;
  - the migration's opening play;
  - the `statusMismatch` decision.
- **Alternatives:**
  - copying Ripple's files into Prism (forbidden by the owner's 2026-12-03 ruling);
  - lifting the whole save as a generic type over a play protocol (it would force one progress embedding and one
    whole-number limit, changing Helix's or Ripple's bytes or codes);
  - a shared `ReplayPlay` protocol for `verifies` (each game's replay check is five lines over its own play; not
    worth a new protocol).

## D2 Prism's trace and kept solutions

- **Decision:** `extension PrismSymphonyAction: TraceableAction`: `turn` and `set` are `.move`; `undo`, `redo`,
  `restart` and `commit` map to their own kinds. `renumbered(tick:)` rebuilds the case at the new tick, and
  `commit(tick:)` gives `.commit(tick:)`. Typealiases: `PrismKeptSolution = KeptSolution<PrismSymphonyAction>` and
  `PrismTrace = ActionTrace<PrismSymphonyAction>`. `PrismSolutions.verifies(_:level:)` replays a solution on a fresh
  `PrismSymphonyPlay`: at most 64 actions, every action accepted, ending `.solved`, and the moves equal to the stated
  moves. `PrismSolutions.reconcile(_:catalog:)` forwards to `KeptSolutions.reconcile`.
- **Alternatives:** a Prism trace of its own (the owner's ruling forbids a copy); saving the target settings (it
  loses the player's path, clarification 4).

## D3 Play restore

- **Decision:** `PrismSymphonyPlay.init?(level:restoring:)` returns nil unless all of these hold:
  - the level fingerprint matches;
  - there is one index per prism, each in 0 … allowed count − 1 (so a fixed prism is at 0);
  - 0 ≤ movesSpent ≤ budget;
  - lastTick ≥ 0;
  - the status is valid by clarification 2: `playing` always; otherwise exactly what `commitStatus` at those
    settings and moves gives.

  The undo and redo stacks start empty. The internal commit judgement is reused, not copied, so the rule has one
  owner.
- **Alternatives:** replaying an action log (unbounded); trusting the stored status (counterexample 1).

## D4 Save form and canonical JSON

- **Decision:** clarification 1's object, written with `StrictJSON.canonical` from plain dictionaries:
  - `play` holds `aided`, `indices`, `lastTick`, `movesSpent` and `status`;
  - the progress is embedded as the object parsed from its canonical bytes;
  - each kept action is the action's own sorted-key JSON.

  Decode order: size, object, keys, level, progress, open, play, kept, settings. Refusals are
  `PuzzleSaveRefusal<PrismCodes>` (`r03-g03.save.<case>`). The status text is parsed by a new internal
  `PrismStatus(text:)` that is exact inverse of `text`; any other string gives `invalidPlay`.
- **Alternatives:** `JSONEncoder` for the whole save (nested key order is not a contract), binary (not auditable).

## D5 Migration 1 → 2

- **Decision:** clarification 3. The step receives the R03-G03-07 progress object and returns `{"kept": [], "level":
  last ?? "ps-001", "play": <that level's start>, "progress": <unchanged>, "settings": {"clues": "system",
  "tutorial": true}}`. A progress that fails `PrismProgress.decode` fails the step (corrupt save; the shell offers
  Reset).

## D6 Controls, hint ladder and refusals

- **Decision:** 13 controls:
  - `prism.turn [prism 0…23, by −1…1]` and `prism.set [prism 0…23, index 0…10]` (the level format's maxima, so any
    valid level is reachable; the play refuses values its level lacks);
  - `play.undo`, `play.redo`, `play.restart`, `play.commit`;
  - `level.open [1…100]`, `hint.next`;
  - `watch.start [1…100]`, `watch.step`, `watch.stop`;
  - `settings.tutorial [0…1]`, `settings.clues [0…2]`.

  The ladder, the aided flag and the refusals behave as in clarification 5. Refusals go through
  `PuzzleRuleCode<PrismCodes>` (`r03-g03.…`).
- **Alternatives:** catalog maxima for the ranges (a later level with more prisms would need a control change);
  one control per prism (more controls, same rules).

## D7 Digest

- **Decision:** domain `r03-g03.prism-symphony.v2`, then the level id, the play fingerprint, the aided flag, the
  progress digest and each kept solution's level, moves and action JSON in order. It never covers the settings, the
  ladder level, watching, the trace, the dropped count or the quality tier.

## D8 Privacy audit

- **Decision:** `CoreTests/PrismSymphonyPrivacyAuditTests.swift` calls `SourcePrivacyAudit.scan(directory:)` on
  `PrismSymphony/Core`, `Scene` and `Experience` (found through `#filePath`): 0 findings. A seeded source string
  built by concatenation must fail. No denylist copy lives in Prism.

## D9 Offline completion and stills

- **Decision:** a host test plays the 100 catalog witnesses through the core. For each level it opens the level
  and sends the committed `PrismSymphonyReplay.setActions` (one set per prism whose target differs from its start,
  prism order, then the commit) as `prism.set` and `play.commit`. It checks that
  all 100 are solved and kept, that all 100 reconcile, and the largest save's size. It reads only bundled resources.
- **Stills:** the simulator suite renders two pairs, each through the R03-G03-05 lit drawing at a fixed tier,
  framing camera, beat 0, with no highlight and clues off. Both pairs must be equal byte for byte:
  - ps-081 mid-level (two sets), before the save and after the restore;
  - the last watching step of ps-041's kept solution, against its solved witness frame.

  They are stored under `docs/apps/prism-symphony/stills-persistence/<runtime>/` with SHA256SUMS.

## D10 Largest save

- **Decision:** the bound case is 100 levels solved, each kept solution using its level's full budget. The budgets
  sum to 829 moves, so there are 829 sets plus 100 commits. All ids are solved and unaided, all 8 cards are seen, and
  the open play carries a long blocked status. A plan-time computation of this save with sorted keys and no
  whitespace gives 40,896 bytes, under the 65,536-byte limit (62 %). The host test builds this save from honest
  traces (repeated sets, then the commit), measures it, and measures save plus restore; the timing is asserted only
  locally, not on CI.

## Analyze amendments (2026-12-04)

- A1: the quickstart's shared filter was corrected to the plan's three suites.
- A2: counterexample 2 is pinned to ps-082 (budget 14); ps-002's budget is 7.
- A3: the offline run reuses `PrismSymphonyReplay.setActions` (constitution XIII), not a new set derivation.
- A4: the named levels' facts were checked against the catalog (§0).

## Implement amendments (2026-12-04)

- I1: `PuzzleSaveParts.object`, `keptEntries`, `screenKept` and `settings` take an explicit `codes: G.Type` argument
  (after `strict:` in `screenKept`): a generic parameter used only in a typed-throws clause cannot be inferred by
  Swift 6.4. A public `keptKeys` set was added. `DigestBuilder` lives in VisualCoreExperience (`StateDigest.swift`).
- I2: strict screening follows Ripple's code: `verifies` runs on every entry and the first failing entry gives
  `badSolution(level)`; the reconciling form hands the valid, non-repeated entries to `reconcile`.
- I3: `PuzzleWatching` also has `solution`, `text`, `stepped(apply:)` (nil past the end, never changes `self`) and a
  conditional `Equatable`; `PrismSolutions.verifies` also requires at least one action and a matching level id.
- I4: research D6's list holds 13 controls (Ripple's 14th, `selector.shift`, has no Prism counterpart); the count
  was corrected in the plan, the contract and T-016. A canonical-looking but unknown status string is `invalidPlay`
  (data-model), a non-string status is `damaged`; settings are read before kept screening (Ripple's error order).
