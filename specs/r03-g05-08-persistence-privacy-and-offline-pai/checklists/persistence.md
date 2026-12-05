# Requirements Quality Checklist: R03-G05-08 — Color Alchemy Spires persistence, privacy and offline paid completion

**Purpose**: unit tests for the requirements of R03-G05-08, modelled on R03-G04-08's persistence.md. It covers
completeness, the save form and the derived tray, status validity, migration, the digest, kept solutions, replay and
watching, refusal codes, the size limit and reset, UX clarity and accessibility, GLSL portability, determinism,
memory, licensing and originality, the shared lifts L1–L3 and their adoption, paid content, privacy and no ads, and
testing and evidence.

**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-05 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are save, migration, restore, kept solutions, watching, offline completion and the privacy audit each
  covered by a story and a requirement? [US1–US5; FR-R03G0508-001 … 010]
- [x] CHK002 Is every field of the save named with its allowed values, including `play.aided`, `play.stacks` and
  `play.status`? [FR-R03G0508-001; clarification 1; data-model.md §Play object]
- [x] CHK003 Is every restore refusal named with a typed reason and a stable code? [FR-R03G0508-002, 008; Key
  Entities: Restore refusal; data-model.md]
- [x] CHK004 Are the invalid-request codes complete for every new control (`level.open`, `hint.next`, `watch.*`,
  `settings.*`) and for a value that is not a whole number? [FR-R03G0508-008; plan.md §Fail-closed paths]
- [x] CHK005 Is the list of new and edited files complete and consistent with the plan's agent ownership? [Spec
  §Proposed files; plan.md file ownership] Corrected at checklist: the spec's shared entry was conditional; it now
  names `PuzzleExperienceCore`, `KeptSolutions.verifies` and `reconcile(_:levels:verifies:)`, `PlayRestoreCheck` and
  `PuzzleSaveRefusal.check(_:)`, the Prism, Ripple and Archipelago adoption with their package manifests, and Helix
  untouched (research D1).
- [x] CHK006 Is the stale-tick case after a restore specified? [Edge Cases]
- [x] CHK007 Is a schema 1 save with a damaged progress specified? [Edge Cases]
- [x] CHK008 Is `hint.next` on an ended play or at the ladder's top specified? [Edge Cases]

## Save form, stacks and the derived tray

- [x] CHK009 Is it stated which state is stored and which is derived or excluded (tray left derived; undo history,
  watching position, carried disc, armed kind, camera, selection excluded)? [FR-R03G0508-001; data-model.md]
- [x] CHK010 Are the stack rules for every cell kind stated with their boundaries (rock empty, fixed spire unchanged,
  plinth 0 … height discs, a kind used at most its count, exactly at height and exactly at count valid)?
  [FR-R03G0508-002; Edge Cases]
- [x] CHK011 Is the order of a stored stack fixed (bottom to top, never sorted) so two saves of one state cannot
  differ? [data-model.md §Play object]
- [x] CHK012 Is a carried disc or an armed kind at suspension resolved to the stacks before the carry? [Edge Cases]

## Status validity and the aided rule

- [x] CHK013 Is the valid stored status defined for every status kind (`playing`, `solved`, `blocked hue`, `blocked
  conflict`, `failed noMovesLeft`, `failed impossible`) with its exact canonical text? [Clarification 2;
  data-model.md §Play status text]
- [x] CHK014 Is the split between `invalidPlay` (unparsable text), `damaged` (not a string) and `statusMismatch` (a
  parsed status the commit rule does not give) stated? [data-model.md §Play status text]
- [x] CHK015 Is the boundary between a blocked status and `failed noMovesLeft` at the last move stated? [Edge Cases:
  "A saved blocked status with every move spent"]
- [x] CHK016 Is a blocked status naming a beam or cell pair the level lacks ruled out? [Impossible states]
- [x] CHK017 Is the aided flag's lifetime (set at hint level 3, kept by restart and restore, cleared by opening a
  level) specified unambiguously? [FR-R03G0508-008; Edge Cases]

## Migration and the digest

- [x] CHK018 Is the only migration step (1 → 2) justified and its defaults (last opened level or cas-001, default
  settings, no kept solutions) stated? [US2/AC1; Assumptions]
- [x] CHK019 Are newer and damaged saves assigned to the shell's recoverable message with Reset, nothing overwritten?
  [US2/AC2; Edge Cases]
- [x] CHK020 Is the digest's coverage stated, including what it excludes, and is it consistent between
  FR-R03G0508-004 and clarification 1? [FR-R03G0508-004; research D7]
- [x] CHK021 Is the digest domain fixed (`r03-g05.color-alchemy-spires.v2`)? [contracts/persistence.md]

## Kept solutions, replay and watching

- [x] CHK022 Is the keep rule (fewer moves wins, a tie keeps the older) and the trace content (effective actions since
  the last restart, then the solving commit) stated? [FR-R03G0508-005; US3/AC1]
- [x] CHK023 Are the replay check and the drop rule (≤ 64 actions, every action accepted, ends solved; drop, count,
  level stays solved) stated, with a real counterexample? [FR-R03G0508-006; Counterexamples 3]
- [x] CHK024 Is the honest bound (≤ 14 actions in this catalog) consistent with the general bound (64)? [Key
  Entities; data-model.md]
- [x] CHK025 Are watching's start, step, stop and its spoken value ("Step p of n") specified, and is it excluded from
  the save and the digest? [FR-R03G0508-007; SC-R03G0508-007; Edge Cases]

## UX clarity and accessibility

- [x] CHK026 Is what the player sees after a restore defined (same level, stacks, tray, moves, status; Undo
  disabled; no carried disc)? [US1; Spec §Replay, invalid actions, UI]
- [x] CHK027 Is every refusal given text that the UI announces (no colour-only signal)? [Spec §Replay, invalid
  actions]

## GLSL portability

- [x] CHK028 Is it stated that no shader changes, so portability is unchanged from R03-G05-07? [plan.md Technical
  Context: "No GLSL change"]

## Determinism

- [x] CHK029 Is restore required to be pure (the same save gives the same digest twice and on every runtime)?
  [US1/AC2; SC-R03G0508-001]
- [x] CHK030 Is the kept-solution trace tick-independent? [Clarifications: ticks renumbered 1 … n]
- [x] CHK031 Are the clock, random sources and device state excluded, and floating point kept out of the save?
  [Non-functional guardrails; FR-R03G0508-001]
- [x] CHK032 Are the stills' states built only from catalog witnesses and rendered from the play's state alone (tier
  0, framing camera, beat 0, no selection or carry)? [Clarifications; research D9; plan.md pre-mortem]

## Memory, size limit and reset

- [x] CHK033 Is the save size bounded by a measurable limit, with a boundary case and a computed worst case?
  [FR-R03G0508-011; Edge Cases: 64 KiB; research D10: kept list 32,430 bytes, save below 40 KB]
- [x] CHK034 Is restore work bounded by arithmetic? [Guardrails: ≤ 100 replays of ≤ 64 actions plus one judge]
- [x] CHK035 Is the timing target measured locally and not asserted on CI? [SC-R03G0508-006]
- [x] CHK036 Is reset's scope (fresh preparation, same seed, only this save cleared, entitlement and other saves
  untouched, quality tier untouched) stated? [FR-R03G0508-012; US1/AC4; contracts/persistence.md]

## Licensing and originality

- [x] CHK037 Is it stated that no art, model or asset is added and that stills come from the GL renderer?
  [Guardrails; SC-R03G0508-008]
- [x] CHK038 Is duplication of the shared persistence pieces and of Archipelago's or Prism's logic ruled out? [Spec
  §Rejection as a duplicate; FR-R03G0508-012]

## Shared lifts L1–L3 and adoption

- [x] CHK039 Is every lifted piece named with its module, and is the game-specific remainder named (constants,
  `gameControls`, `playAction`, the two texts, the quality tier)? [plan.md Summary; research D1;
  contracts/persistence.md]
- [x] CHK040 Is the byte stability of Prism, Ripple and Archipelago (save bytes, digests, refusal codes, control
  lists, public names) a stated, measurable condition? [FR-R03G0508-012; Exit gates: pinned digests and the
  package manifest check]
- [x] CHK041 Is Helix's exclusion stated with its reason, so the lift cannot change it by accident? [research D1:
  its own core, R03-G04-08 amendment I3]
- [x] CHK042 Is the public-settable `session` of the shared protocol justified and the quality tier kept per game to
  protect its clamp? [contracts/persistence.md]

## Paid content, privacy and no ads

- [x] CHK043 Is entitlement assigned to the shell's shared purchase controller, with nothing added by the game?
  [Assumptions: E-15]
- [x] CHK044 Are the forbidden interfaces fixed by one shared list, and are the scanned folders named?
  [FR-R03G0508-010; research D8: `SourcePrivacyAudit`]
- [x] CHK045 Is the audit itself required to fail on a seeded violation, and the four earlier games' audits to stay
  at 0? [SC-R03G0508-005]
- [x] CHK046 Is the save's content restricted to game facts (no time, identifier, locale or location)? [US5;
  FR-R03G0508-001]
- [x] CHK047 Is offline completion measurable (100 of 100 levels with bundled data, and a defined witness play
  including the lift for kind −1)? [US4; SC-R03G0508-004; FR-R03G0508-009; Assumptions]

## Testing and evidence

- [x] CHK048 Does each success criterion name a count or an exact comparison? [SC-R03G0508-001 … 008]
- [x] CHK049 Are device-only items separated and tagged for after ImplementationLock-100? [Exit gates; quickstart.md
  step 5]
- [x] CHK050 Are the evidence types named? [Exit gates; quickstart.md]
  - command exit (run-check);
  - independent replay proof (kept solutions replayed on a fresh play);
  - final render screenshots (PNG with SHA-256);
  - source hash (the commit);
  - simulator result (the run log and xcresult);
  - later, signed device samples.
- [x] CHK051 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates: "proven by a run-check
  attestation with exit 0 (never by a checkbox)"]
- [x] CHK052 Is each counterexample tied to a refusal or a drop that a test can observe? [Spec §Counterexamples;
  SC-R03G0508-003; FR-R03G0508-006]
- [x] CHK053 Is the plan's correction of the still level (cas-023 → cas-081) carried into the spec's US1/AC1 and
  SC-R03G0508-008? [plan.md Analysis amendment P1]
