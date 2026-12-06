# Requirements Quality Checklist: R03-G07-08 — Bessel Fountain persistence, privacy and offline paid completion

**Purpose**: unit tests for the requirements of R03-G07-08, modelled on R03-G06-08's persistence.md. It covers
completeness, the save form and the reachable settings, status validity, migration, the digest, kept solutions, replay
and watching, refusal codes, the per-game size limit L1 and its no-change proof for the six earlier games, reset, UX
clarity and accessibility, GLSL portability, determinism, memory, licensing and originality, paid content, privacy
and no ads, and testing and evidence.

**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-06 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are save, migration, restore, kept solutions, watching, offline completion and the privacy audit each
  covered by a story and a requirement? [US1–US5; FR-R03G0708-001 … 010]
- [x] CHK002 Is every field of the save named with its allowed values, including `play.aided`, `play.setting` and
  `play.status`? [FR-R03G0708-001; Clarifications: save form; data-model.md §Play object]
- [x] CHK003 Is every restore refusal named with a typed reason and a stable code? [FR-R03G0708-002, 008; Key
  Entities: Restore refusal; data-model.md]
- [x] CHK004 Are the invalid-request codes complete for every new control (`level.open`, `hint.next`, `watch.*`,
  `settings.*`, `fountain.step`) and for a value that is not a whole number? [FR-R03G0708-008; plan.md §Fail-closed
  paths; research D6]
- [x] CHK005 Is the list of new and edited files complete and consistent with the plan's agent ownership? [Spec
  §Proposed files; plan.md file ownership] Corrected at checklist: the spec's shared entry also allowed "any further
  lift the copy check finds"; the plan's copy check found none, so the spec now names only the per-game limit in
  `PuzzleSave.swift` and its tests.
- [x] CHK006 Is the stale-tick case after a restore specified? [Edge Cases]
- [x] CHK007 Is a schema 1 save with a damaged progress specified? [Edge Cases]
- [x] CHK008 Is `hint.next` on an ended play or at the ladder's top specified? [Edge Cases]

## Save form and reachable settings

- [x] CHK009 Is it stated which state is stored and which is excluded (undo history, watching position, drag
  preview, camera, ripple phase, selection)? [FR-R03G0708-001; Session Q2; data-model.md]
- [x] CHK010 Are the setting rules for every slot kind stated with their boundaries (fixed at its start term,
  amplitude at its start mode, full mode in its list, levels ±L valid and ±(L + 1) invalid, Σ |level| = P valid and
  P + 1 invalid)? [FR-R03G0708-002; Session Q1; Edge Cases]
- [x] CHK011 Is the stored setting form fixed (`[mode, level]` pairs in slot order, integers) so two saves of one
  state cannot differ? [data-model.md §Play object; plan.md §Numeric stability]
- [x] CHK012 Is a drag in progress at suspension resolved to the setting before the drag? [Edge Cases]
- [x] CHK013 Is the claim that the setting rules equal the reachable set justified, not merely asserted?
  [Clarifications: the reachable settings; Session Q1; research D3]

## Status validity and the aided rule

- [x] CHK014 Is the valid stored status defined for every status kind (`playing`, `solved`, `blocked crownUnmet`,
  `blocked lidContact`, `failed noMovesLeft`, `failed impossible`) with its exact canonical text? [Clarifications:
  stored status; data-model.md §Play status text]
- [x] CHK015 Is the split between `invalidPlay` (unparsable text), `damaged` (not a string) and `statusMismatch` (a
  parsed status the commit rule does not give) stated? [data-model.md §Play status text]
- [x] CHK016 Is the boundary between a blocked status and `failed noMovesLeft` at the last move stated? [Edge Cases:
  "A saved blocked status with every move spent"]
- [x] CHK017 Is a blocked status naming a ring or lid the level lacks ruled out? [Impossible states; research D3]
- [x] CHK018 Is the aided flag's lifetime (set by the hint ladder, kept by restart and restore, cleared by opening a
  level) specified unambiguously? [FR-R03G0708-008; Clarifications: aided flag; Edge Cases]

## Migration and the digest

- [x] CHK019 Is the only migration step (1 → 2) justified and its defaults (last opened level or bf-001, default
  settings, no kept solutions) stated? [US2/AC1; Assumptions; research D5]
- [x] CHK020 Are newer and damaged saves assigned to the shell's recoverable message with Reset, nothing overwritten?
  [US2/AC2; Edge Cases]
- [x] CHK021 Is the digest's coverage stated, including what it excludes, and is it consistent between
  FR-R03G0708-004 and the save-form clarification? [FR-R03G0708-004; research D7]
- [x] CHK022 Is the digest domain fixed (`r03-g07.bessel-fountain.v2`)? [Clarifications; contracts/persistence.md]

## Kept solutions, replay and watching

- [x] CHK023 Is the keep rule (fewer moves wins, a tie keeps the older) and the trace content (effective steps since
  the last restart, then the solving commit) stated? [FR-R03G0708-005; US3/AC1]
- [x] CHK024 Are the replay check and the drop rule (≤ 64 actions, every action accepted, ends solved; drop, count,
  level stays solved) stated, with a real counterexample? [FR-R03G0708-006; Counterexamples 3]
- [x] CHK025 Is the honest bound (≤ 15 actions in this catalog) consistent with the general bound (64)? [Key
  Entities; data-model.md]
- [x] CHK026 Are watching's start, step, stop and its spoken value ("Step p of n") specified, and is it excluded from
  the save and the digest? [FR-R03G0708-007; SC-R03G0708-007; Edge Cases]
- [x] CHK027 Is the stored form of a kept action fixed, including its dial and control id? [Clarifications: kept
  solution; research D2; data-model.md]

## Per-game size limit (L1) and the earlier games

- [x] CHK028 Is the reason for a limit above the shared 65,536 measured, not assumed (the full-budget kept
  solutions alone are 70,512 bytes)? [Clarifications: save size limit; research D8]
- [x] CHK029 Is the new limit stated with its boundary (131,072 accepted, 131,073 refused before parsing) and
  checked against the app snapshot limit and the storage quota? [FR-R03G0708-011; Edge Cases; Session Q5]
- [x] CHK030 Is the no-change condition for the six earlier games measurable (their 65,536 boundary, save bytes,
  digests and refusal codes)? [FR-R03G0708-011, 012; SC-R03G0708-006; quickstart.md step 2]
- [x] CHK031 Is the shape of L1 fixed (a protocol requirement with a default, not a raised shared constant), with the
  rejected alternatives recorded? [Session Q5; research D1; contracts/persistence.md]
- [x] CHK032 Are the clones judged per game listed with the rule that classifies them? [research D1; plan.md §Copy
  check]

## UX clarity and accessibility

- [x] CHK033 Is what the player sees after a restore defined (same level, modes, levels, moves, status; Undo
  disabled; no selection or preview; the authored first view)? [US1; Session Q2; Spec §Replay, invalid actions, UI]
- [x] CHK034 Is every refusal given text that the UI announces (no colour-only signal)? [Spec §Replay, invalid
  actions]

## GLSL portability

- [x] CHK035 Is it stated that no shader changes, so portability is unchanged from R03-G07-07? [plan.md Technical
  Context: "No GLSL change"]

## Determinism

- [x] CHK036 Is restore required to be pure (the same save gives the same digest twice and on every runtime)?
  [US1/AC2; SC-R03G0708-001]
- [x] CHK037 Is the kept-solution trace tick-independent? [Clarifications: ticks renumbered 1 … n]
- [x] CHK038 Are the clock, random sources and device state excluded, and floating point kept out of the save?
  [Non-functional guardrails; FR-R03G0708-001; plan.md §Numeric stability]
- [x] CHK039 Are the proof states built only from catalog witnesses and named steps, and the stills rendered from
  the play's state alone (highest tier, authored first view, frame time 0, no selection or preview, clues off)?
  [Session Q2, Q3; research D10; plan.md pre-mortem]

## Memory and reset

- [x] CHK040 Is restore work bounded by arithmetic? [Guardrails: ≤ 100 replays of ≤ 64 actions plus one judgement]
- [x] CHK041 Is the timing target measured locally and not asserted on CI? [SC-R03G0708-006]
- [x] CHK042 Is reset's scope (fresh preparation, same seed, only this save cleared, entitlement and other saves
  untouched, quality tier untouched) stated? [FR-R03G0708-012; US1/AC4; contracts/persistence.md]

## Licensing and originality

- [x] CHK043 Is it stated that no art, model or asset is added and that stills come from the GL renderer?
  [Guardrails; SC-R03G0708-008]
- [x] CHK044 Is duplication of the shared persistence pieces and of Locksmith's or Spires' logic ruled out? [Spec
  §Rejection as a duplicate; FR-R03G0708-012]

## Paid content, privacy and no ads

- [x] CHK045 Is entitlement assigned to the shell's shared purchase controller, with nothing added by the game?
  [Assumptions: E-15]
- [x] CHK046 Are the forbidden interfaces fixed by one shared list, and are the scanned folders named?
  [FR-R03G0708-010; research D9: `SourcePrivacyAudit`]
- [x] CHK047 Is the audit itself required to fail on a seeded violation, and the six earlier games' audits to stay
  at 0? [SC-R03G0708-005]
- [x] CHK048 Is the save's content restricted to game facts (no time, identifier, locale or location)? [US5;
  FR-R03G0708-001]
- [x] CHK049 Is offline completion measurable (100 of 100 levels with bundled data, and a defined witness play: each
  triple a step with its canonical control, then a commit)? [US4; SC-R03G0708-004; FR-R03G0708-009; Assumptions]

## Testing and evidence

- [x] CHK050 Does each success criterion name a count or an exact comparison? [SC-R03G0708-001 … 008]
- [x] CHK051 Are device-only items separated and tagged for after ImplementationLock-100? [Exit gates; quickstart.md
  step 5]
- [x] CHK052 Are the evidence types named? [Exit gates; quickstart.md]
  - command exit (run-check);
  - independent replay proof (kept solutions replayed on a fresh play);
  - final render screenshots (PNG with SHA-256);
  - source hash (the commit);
  - simulator result (the run log and xcresult);
  - later, signed device samples.
- [x] CHK053 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates: "proven by a run-check
  attestation with exit 0 (never by a checkbox)"]
- [x] CHK054 Is each counterexample tied to a refusal or a drop that a test can observe? [Spec §Counterexamples;
  SC-R03G0708-003; FR-R03G0708-006]
