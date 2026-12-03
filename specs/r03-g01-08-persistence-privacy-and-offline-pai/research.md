# Research: R03-G01-08 — Harmonic Helix: Persistence, privacy and offline paid completion

**Date**: 2026-12-03 · **Spec**: [spec.md](spec.md) · **Plan**: [plan.md](plan.md)

## §0 Public APIs checked in code (read-only, 2026-12-03)

- `ExperienceCore` (VisualCoreExperience): `migrations`, `controls`, `prepare(seed:)`, `update(step:)`,
  `apply(_:) -> ActionResult`, `reset()`, `writeDigest(into:)`, `snapshotPayload()`, `restore(payload:seed:)`,
  `outcome`. `ExperienceControl(id:ranges:)`, `ExperienceAction(control:values:step:)`, `ActionResult.accepted /
  .rejected(ActionRejection)`, `ActionRejection.rule(code:)` (code `action.rule.<code>`), `ExperienceOutcome(code:)`.
- `MigrationChain(currentVersion:steps:)` with `[String: Any] → [String: Any]` steps (VisualCorePersistence).
- `SavedStateStore`: one save per experience, atomic replace, quarantine, `snapshot.newer-schema`.
- `ExperienceConformance.run(_:id:plan:)`: the eight shared checks (determinism, digest stability, rejected actions
  leave the digest, snapshot round trip, reset, tier independence …).
- `HarmonicHelixPlay(level:)`, `apply(_:)`; `HarmonicHelixState` (levelFingerprint, steps, movesSpent, lastTick,
  status, `fingerprint`); `HelixStatus` canonical text; `HarmonicHelixAction` Codable; a restart sets 0 moves spent;
  a stale tick is refused.
- `HelixProgress` (schema 1, canonical `encoded()`, `digest`, typed `decode`), `HelixGuideSettings` (Codable).
- Round-2 pattern: `StarlightSurveyorsExperienceCore` (Core target, Presentation folder) with a private Codable
  payload, a digest domain string and restore refusals.

No VisualCore or VisualCoreRendering change. No ADR.

## D1 Where the pieces live

- **Decision:** solutions and the checked play restore in Core (they read only the rules); the save and the experience
  core in Scene (they need `HelixGuideSettings` and `VisualCoreExperience`, which Scene already has).
- **Alternatives:** everything in Core (Core would gain the experience SDK and the clue settings); a new target (no
  need).

## D2 Play restore

- **Decision:** `HarmonicHelixPlay.init?(level:restoring:)` takes a state and returns nil unless: the level
  fingerprint matches; steps count = dials and each step in 0 … steps−1; 0 ≤ movesSpent ≤ budget; lastTick ≥ 0;
  and the status is reachable: `playing` always (with moves ≤ budget), otherwise the status a commit at lastTick on
  those steps and moves gives. Undo and redo stacks start empty.
- **Alternatives:** replay the action log (unbounded, clarification 1); trust the stored status (counterexample 1).

## D3 Save form and canonical JSON

- **Decision:** clarification 2's object, written with `JSONSerialization` sorted keys from plain dictionaries (the
  progress embedded as the object parsed from its canonical bytes, so its own canonical form is preserved), ≤ 64 KiB
  checked on the raw bytes first. Decode re-checks every field (types, known keys only, level ids in the catalog, kept
  sorted and unique, settings values) and returns `HelixSaveRefusal`.
- **Alternatives:** `JSONEncoder` (key order is not a contract for nested dictionaries), binary (not auditable).

## D4 Migration 1 → 2

- **Decision:** step 1 receives the R03-G01-07 progress object and returns `{"kept": [], "level": last ?? "hh-001",
  "play": <start of that level, tick 0>, "progress": <unchanged>, "settings": {"clues": "system", "tutorial":
  true}}`. The catalog is read through the per-process cache. A progress that fails `HelixProgress.decode` fails the
  step (the engine reports it as corrupt; the shell offers Reset).
- **Alternatives:** a play-less form (an optional key in the canonical form).

## D5 Kept solutions

- **Decision:** `HelixSolutions.trace(of:)` keeps a history of accepted actions in the core (not in the save): turns
  and sets push, undo pops into a redo list, redo pushes back, restart clears, a blocked commit is ignored; on a solve
  the trace is the list plus the commit, ticks renumbered 1 … n. Keep when moves < kept moves. `reconcile` replays
  each on a fresh play (≤ 64 actions, all accepted, ends solved, moves equal), dropping failures and counting them.
- **Alternatives:** traces from the play's own stacks (not public; would need a Core API anyway).

## D6 Controls and refusals

- **Decision:** 12 controls: `dial.turn [dial 0…5, by −32…32]`, `dial.set [dial 0…5, step 0…63]`, `play.undo`,
  `play.redo`, `play.restart`, `play.commit`, `level.open [1…100]`, `watch.start [1…100]`, `watch.step`,
  `watch.stop`, `settings.tutorial [0…1]`, `settings.clues [0…2]`. The action's `step` is the play tick. Refusal codes
  `r03-g01.locked`, `r03-g01.no-solution`, `r03-g01.watch-end`, `r03-g01.watching`, `r03-g01.not-whole`, and the
  play's reasons as `r03-g01.<reason>`.
- **Alternatives:** one control per dial (more controls, same rules).

## D7 Digest

- **Decision:** domain `r03-g01.harmonic-helix.v2`, then the level id, the play fingerprint, the progress digest and
  each kept solution's level, moves and action JSON in order. Not the settings, watching, history, dropped count.

## D8 Privacy audit

- **Decision:** a host test lists every `.swift` file under `HarmonicHelix/Core`, `Scene` and `Experience` (via
  `#filePath`), strips comments, and searches clarification 5's imports and tokens; a pure function
  `HelixPrivacyAudit.findings(source:)` is tested with a seeded string.
- **Alternatives:** a script outside Swift (not run by `swift test`).

## D9 Offline completion

- **Decision:** a host test plays the 100 catalog witnesses through `HarmonicHelixExperienceCore` (open, sets,
  commit), checks all solved, 100 kept, reconciliation of all 100, and the save size; it uses only bundled resources.

## D10 Stills

- **Decision:** the simulator suite renders the lit drawing of hh-061 mid-level (2 sets) before save and after
  restore, and the last step of watching hh-041's kept solution against the solved witness frame; both pairs equal
  byte for byte; stored under `docs/apps/harmonic-helix/stills-persistence/<runtime>/`.
