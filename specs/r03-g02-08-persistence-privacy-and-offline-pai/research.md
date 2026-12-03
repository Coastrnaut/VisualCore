# Research: R03-G02-08 — Ripple Clockwork: Persistence, privacy and offline paid completion

**Date**: 2026-12-03 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-03)

- `ExperienceCore` (VisualCoreExperience): `migrations`, `controls`, `prepare(seed:)`, `update(step:)`,
  `apply(_:) -> ActionResult`, `reset()`, `writeDigest(into:)`, `snapshotPayload()`, `restore(payload:seed:)`,
  `outcome`; `ExperienceControl(id:ranges:)`, `ExperienceAction(control:values:step:)`, `ActionResult`,
  `ActionRejection.rule(code:)`, `ExperienceOutcome(code:)`; `ExperienceConformance.run`.
- `MigrationChain(currentVersion:steps:)` (VisualCorePersistence); `SavedStateStore` (one save per experience, atomic
  replace, quarantine, `snapshot.newer-schema`); `DigestBuilder` (VisualCoreDiagnostics).
- `RippleClockworkPlay(level:)`, `apply(_:)`; `RippleClockworkState(levelFingerprint:settings:movesSpent:lastTick:
  status:)` is public and `Codable`; `fingerprint` excludes `lastTick`; `ClockStatus` canonical text (`playing`,
  `solved`, `blocked node o t`, `blocked volume t s v`, `failed noMovesLeft|impossible`); `RippleClockworkAction`
  synthesized `Codable` (`{"shift":{"by":1,"selector":0,"tick":3}}`); `RippleClockworkField.judge`; turn, set and
  shift cost one move; a level `certifiedImpossible` fails `impossible` on commit.
- `ClockProgress` = `LevelProgress<ClockLevelRules>` (schema 1, `encoded()`, `digest`, typed `decode`); `HintLadder`
  (`advanced()`, `reset()`, `aided`); `GuideSettings` (Codable: `tutorial`, `clues`).
- Harmonic Helix R03-G01-08 (`HarmonicHelixSolutions.swift`, `HarmonicHelixSave.swift`,
  `HarmonicHelixExperienceCore.swift`, `CoreTests/HarmonicHelixPrivacyAudit.swift`): the game-independent logic is
  the trace's stack mirroring, the keep rule, reconciliation, the "Step p of n" text, the strict integer and boolean
  readers, exact-key objects, sorted-key bytes, the size check, the settings object and the refusal taxonomy.

## D1 What is lifted, and where

- **Decision:** five shared files (plan §Summary): `KeptSolutions.swift` in VisualCoreSimulation (it needs nothing
  but Foundation and is game logic, like `LevelProgression`); `StrictJSON.swift` in VisualCorePersistence (a decode
  helper of stored payloads); `PuzzleSaveForm.swift` in VisualCoreExperience (it needs `GuideSettings`, which lives
  there); `SourcePrivacyAudit.swift` in VisualCoreTestSupport (test-only, rule R5, so the denylist never ships — the
  R03-G01-08 lesson that moved Helix's audit out of its Core). Game-specific parts stay in the games: the play
  restore (it knows the rules), the save's play object, the catalog cache, the controls and the digest domain.
- **Alternatives:** one new module (a package-map change and an ADR for no gain); copying Helix's files into Ripple
  (rejected by the owner's ruling); the audit in VisualCoreExperience (would ship the denylist; `check_no_tracking`
  fails the app build).

## D2 Generic shape

- **Decision:** generic value types over the game's action, as `LevelProgress<Rules>` did at R03-G02-07:
  `TraceableAction` declares `traceKind` (`move`, `undo`, `redo`, `restart`, `commit`), `renumbered(tick:)` and
  `static func commit(tick:)`; `ActionTrace<Action: TraceableAction>` mirrors the play's stacks (moves, restarts and
  commits push and clear the redo list; undo and redo move one entry) and returns the effective moves since the last
  restart plus one commit, ticks 1 … n, only when they number exactly the moves spent, else nil;
  `KeptSolution<Action>` (`level`, `actions`, `moves`, Codable with those keys); `KeptSolutions.maxActions = 64`,
  `keeps(_:over:)`, `reconcile(_:verifies:)` (caller-supplied check; one per level, first kept, sorted by level id,
  dropped count); `SolutionWatch<Action>` (solution, `index`, `count`, `next`, `advanced()`, `text` "Step p of n").
  Codes: `PuzzleCodePrefix` (`static var codePrefix`), `PuzzleSaveRefusal<Game>` with the eight cases and `code`,
  `PuzzleRuleCode<Game>` statics. Generic types cannot hold stored statics, so constants are computed statics.
- **Alternatives:** protocols with associated types on the games' own types (each game would re-declare the logic);
  closures for every step (harder to test, no shared value).

## D3 Helix adoption without changing a byte

- **Decision:** `HelixKeptSolution = KeptSolution<HarmonicHelixAction>`, `HelixTraceRecorder =
  ActionTrace<HarmonicHelixAction>` with a constrained extension keeping `record(_:accepted:)` and
  `solution(level:solved:)`; `HelixSolutions` keeps its name and forwards `maxActions`, `keeps`, `verifies` and
  `reconcile(_:catalog:)` to the shared rules; `HelixSaveRefusal = PuzzleSaveRefusal<HelixCodes>` (`codePrefix`
  "r03-g01", so `code` stays `r03-g01.save.<case>`); the save's strict readers and settings object call `StrictJSON`
  and `GuideSettings.decode(jsonObject:)`; `HarmonicHelixExperienceRule`'s codes come from `PuzzleRuleCode<HelixCodes>`
  with the same strings; `HelixPrivacyAudit` forwards to `SourcePrivacyAudit`. Proof: Helix's save fixtures, pinned
  digests, refusal-code tests and its regression on both runtimes pass unchanged.
- **Alternatives:** leaving Helix on its own copies (two implementations of one rule, the owner's ruling forbids it);
  changing Helix's codes to a shared prefix (changes stored and tested strings).

## D4 Play restore

- **Decision:** `RippleClockworkPlay.init?(level:restoring:)` returns nil unless: the level fingerprint matches; one
  step per dial, each in 0 … steps − 1; one ratio index per selector, each in 0 … allowed − 1; 0 ≤ movesSpent ≤
  budget; lastTick ≥ 0; and the status is valid by clarification 6 (`playing` always; otherwise exactly what a commit
  at those settings and moves gives). Undo and redo stacks start empty.
- **Alternatives:** replaying an action log (unbounded); trusting the stored status (counterexample 1).

## D5 Save form and canonical JSON

- **Decision:** clarification 2's object (`play` with `aided`, `lastTick`, `movesSpent`, `ratioIndices`, `status`,
  `steps`), written with `StrictJSON.canonical` (JSONSerialization, sorted keys) from plain dictionaries, the progress
  embedded as the object parsed from its canonical bytes, kept actions as each action's own sorted-key JSON. Decode
  order as Helix's (size, object, keys, level, progress, open, play, kept, settings), with `PuzzleSaveRefusal`.
- **Alternatives:** `JSONEncoder` for the whole save (nested key order is not a contract), binary (not auditable).

## D6 Migration 1 → 2

- **Decision:** the step receives the R03-G02-07 progress object and returns `{"kept": [], "level": last ??
  "rc-001", "play": <start of that level: start settings, 0 moves, tick 0, playing, aided false>, "progress":
  <unchanged>, "settings": {"clues": "system", "tutorial": true}}`; a progress that fails `ClockProgress.decode`
  fails the step (corrupt save; the shell offers Reset).

## D7 Controls, hint ladder and refusals

- **Decision:** 14 controls: `dial.turn [dial 0…2, by −63…63]`, `dial.set [dial 0…2, step 0…63]`, `selector.shift
  [selector 0…1, by −1…1]`, `play.undo`, `play.redo`, `play.restart`, `play.commit`, `level.open [1…100]`,
  `hint.next`, `watch.start [1…100]`, `watch.step`, `watch.stop`, `settings.tutorial [0…1]`, `settings.clues [0…2]`
  (ranges cover the catalog maxima of 3 dials, 2 selectors and 64 steps; the play refuses values its level lacks).
  The ladder level advances on `hint.next` (refused while watching), resets to 0 after an accepted turn, set, shift,
  undo, redo or restart, and sets the play's aided flag at 3; `level.open` starts a new, unaided play; a solving
  commit records `unaided: !aided`. Refusals via `PuzzleRuleCode<ClockCodes>` (`r03-g02.…`).
- **Alternatives:** hints outside the core (clarification 9 rejects it); one control per dial (more controls, same
  rules).

## D8 Digest

- **Decision:** domain `r03-g02.ripple-clockwork.v2`, then the level id, the play fingerprint, the aided flag, the
  progress digest and each kept solution's level, moves and action JSON in order. Never the settings, the ladder
  level, watching, the trace, the dropped count or the quality tier.

## D9 Privacy audit

- **Decision:** `SourcePrivacyAudit.findings(source:)` (the Helix algorithm: comments stripped by a state machine that
  respects plain, multi-line and raw string literals; imports matched on `import` lines with attributes, modifiers
  and kinds; tokens as substrings) and `scan(directory:)` (every `.swift` file under a folder, sorted); the Ripple
  test scans `RippleClockwork/Core`, `Scene` and `Experience` via `#filePath` and a seeded string must fail. The
  denylist is built by concatenation in the source, as Helix's is.

## D10 Offline completion and stills

- **Decision:** a host test plays the 100 catalog witnesses through the core (open, turn/shift per witness move,
  commit), checks 100 solved and kept, reconciliation of all 100 and the largest save's size; it reads only bundled
  resources. The simulator suite renders rc-081 mid-level (two moves) before save and after restore, and the last
  watching step of rc-041's kept solution against its solved witness frame; both pairs equal byte for byte; stored
  under `docs/apps/ripple-clockwork/stills-persistence/<runtime>/`.
