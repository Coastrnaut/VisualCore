# Requirements Quality Checklist: R03-G04-08 — Harmonic Archipelago persistence, privacy and offline paid completion

**Purpose**: unit tests for the requirements of R03-G04-08, modelled on R03-G03-08's persistence.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no ads, the shared lift, and testing and evidence.

**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-04 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are save, migration, restore, kept solutions, watching, offline completion and the privacy audit each
  covered by a story and a requirement? [US1–US5; FR-001 … FR-010]
- [x] CHK002 Is every field of the save named with its allowed values, including `play.aided`, `play.modes` and
  `play.steps`? [FR-001; clarification 1; data-model.md]
- [x] CHK003 Is every restore refusal named with a typed reason and a stable code? [FR-002, FR-008; Key Entities:
  Restore refusal; data-model.md]
- [x] CHK004 Are the invalid-request codes complete for every new control (`level.open`, `hint.next`, `watch.*`,
  `settings.*`)? [FR-008; clarification 5: `hint.next` refused `r03-g04.watching`]
- [x] CHK005 Is the list of new and edited files complete and consistent with the plan's agent ownership? [Spec
  §Proposed files; plan.md file ownership] Corrected at checklist: the spec's shared entry was conditional; it now
  names the `PuzzleSaveParts` additions, `PuzzleCoreParts` and its tests, and the Prism, Ripple and Helix edits
  (research D1).
- [x] CHK006 Is the stale-tick case after a restore specified? [Edge Cases]
- [x] CHK007 Is a schema 1 save with a damaged progress specified? [Edge Cases]
- [x] CHK008 Is `hint.next` on an ended play or at the ladder's top specified? [Edge Cases]

## Status validity and the aided rule

- [x] CHK009 Is the valid stored status defined for every status kind (`playing`, `solved`, `blocked missedStone`,
  `blocked touchedVolume`, `blocked crossing`, `failed noMovesLeft`, `failed impossible`) with its exact text?
  [Clarification 2; data-model.md §Play status text]
- [x] CHK010 Is the boundary between a blocked status and `failed noMovesLeft` at the last move stated? [Edge Cases:
  "A saved blocked status with every move spent"]
- [x] CHK011 Is the aided flag's lifetime (set at hint level 3, kept by restart and restore, cleared by opening a
  level) specified unambiguously? [Clarification 5; Edge Cases]
- [x] CHK012 Are a fixed control's only valid stored value (0) and the no-wrap rule for stored mode indices and phase
  steps stated? [Edge Cases; research D3]
- [x] CHK013 Is the stored blocked reason on a drifting level tied to the judge over all membrane ticks, and the shown
  membrane tick excluded? [Edge Cases: "A drifting level saved at a blocked status"]

## UX clarity and accessibility

- [x] CHK014 Is what the player sees after a restore defined (same level, modes, steps, moves, status; Undo
  disabled)? [US1; Spec §Replay, invalid actions, UI]
- [x] CHK015 Are the watching controls and their spoken value ("Step p of n") specified? [FR-007; SC-007; Spec §UI]
- [x] CHK016 Is it stated that the shell owns the recoverable message, with Reset, for newer and damaged saves? [US2;
  Assumptions; Edge Cases]
- [x] CHK017 Is every refusal given text that the UI announces (no colour-only signal)? [Spec §Replay, invalid
  actions]

## GLSL 3 portability

- [x] CHK018 Is it stated that no shader changes, so portability is unchanged from R03-G04-07? [plan.md Technical
  Context: "No GLSL change"]

## Determinism

- [x] CHK019 Is the digest's coverage stated, including what it excludes, and is it consistent between FR-004 and
  clarification 1? [FR-004; clarification 1; research D7]
- [x] CHK020 Is restore required to be pure (the same save gives the same digest twice and on every runtime)?
  [SC-001]
- [x] CHK021 Is the kept-solution trace tick-independent? [Clarification 4: ticks renumbered 1 … n]
- [x] CHK022 Are the clock, random sources and device state excluded, and floating point kept out of the save?
  [Non-functional guardrails; plan.md §Numeric stability]

## Memory and performance

- [x] CHK023 Is the save size bounded by a measurable limit, with a boundary case and a computed worst case?
  [FR-011; Edge Cases: 64 KiB; research D10: kept list 41,065 bytes, save about 45 KB]
- [x] CHK024 Is restore work bounded by arithmetic? [Guardrails: ≤ 100 replays of ≤ 64 actions plus one judge]
- [x] CHK025 Is the timing target measured locally and not asserted on CI? [SC-006]

## Licensing and originality

- [x] CHK026 Is it stated that no art, model or asset is added and that stills come from the GL renderer?
  [Guardrails; SC-008]
- [x] CHK027 Is duplication of the shared persistence pieces and of Prism's logic ruled out? [Spec §Rejection as a
  duplicate; FR-012]

## Shared lift

- [x] CHK028 Is every lifted piece named with its module, and is the game-specific remainder named? [plan.md
  Summary; research D1]
- [x] CHK029 Is the byte stability of Prism, Ripple and Helix (save bytes, digests, refusal codes, control lists) a
  stated, measurable condition? [FR-012; Guardrails; Exit gates: their suites with their pinned digests]
- [x] CHK030 Are Helix's known differences (whole-number limit, progress re-serialisation, its own kept bound) named,
  so the lift cannot unify them by accident? [research §0, D1]
- [x] CHK031 Is the shared audit placed where its denylist never ships in the app? [research D8;
  VisualCoreTestSupport]

## Paid content, privacy and no ads

- [x] CHK032 Is entitlement assigned to the shell's shared purchase controller, with nothing added by the game?
  [Overrides: Money; Assumptions]
- [x] CHK033 Are the forbidden interfaces fixed by one shared list, and are the scanned folders named? [FR-010;
  research D8: `SourcePrivacyAudit` over Core, Scene and Experience]
- [x] CHK034 Is the audit itself required to fail on a seeded violation? [SC-005]
- [x] CHK035 Is the save's content restricted to game facts (no time, identifier, locale or location)? [US5; FR-001]
- [x] CHK036 Is offline completion measurable (100 of 100 levels with bundled data, and a defined witness play)?
  [US4; SC-004; FR-009; research D9]

## Testing and evidence

- [x] CHK037 Does each success criterion name a count or an exact comparison? [SC-001 … SC-008]
- [x] CHK038 Are device-only items separated and tagged for after ImplementationLock-100? [Exit gates]
- [x] CHK039 Are the evidence types named? [Exit gates; quickstart.md]
  - command exit (run-check);
  - independent replay proof (kept solutions replayed on a fresh play);
  - final render screenshots (PNG with SHA-256);
  - source hash (the commit);
  - simulator result (the run log and xcresult);
  - later, signed device samples.
- [x] CHK040 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates: "proven by a run-check
  attestation with exit 0 (never by a checkbox)"]
- [x] CHK041 Is each counterexample tied to a refusal or a drop that a test can observe? [Spec §Counterexamples;
  SC-003; FR-006]
