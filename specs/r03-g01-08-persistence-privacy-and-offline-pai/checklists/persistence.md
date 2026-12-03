# Requirements Quality Checklist: R03-G01-08 — Harmonic Helix persistence, privacy and offline paid completion

**Purpose**: unit tests for the requirements of R03-G01-08, modelled on R03-G01-07's guide.md. Covers completeness,
UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and originality, paid
content, privacy and no-ads, and testing and evidence.

**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the three contract elements (version profiles, local save, migration) each covered by a story and a
  requirement? [US1, US2; FR-001, FR-003]
- [x] CHK002 Is every field of the save named with its allowed values? [FR-001; clarification 2; data-model.md]
- [x] CHK003 Is every restore refusal named with a typed reason and a stable code? [FR-002; data-model.md]
- [x] CHK004 Are the invalid-request codes complete for every new control? [FR-008] Corrected at checklist:
  `r03-g01.not-whole` and the play's reasons as `r03-g01.<reason>` added.
- [x] CHK005 Is the list of new and edited files complete and consistent with the plan? [Spec §Proposed files]
  Corrected at checklist: the save moved to Scene, the audit and the play edit added, fixtures under SceneTests.
- [x] CHK006 Is the stale-tick case after a restore specified? [Edge Cases] Corrected at checklist: added.
- [x] CHK007 Is a schema 1 save with a damaged progress specified? [Edge Cases] Corrected at checklist: added.

## UX clarity and accessibility

- [x] CHK008 Is what the player sees after a restore defined (same level, steps, moves, status; Undo disabled)?
  [US1/AC1, AC3]
- [x] CHK009 Are the watching controls and their spoken value ("Step p of n") specified? [US3/AC2; Spec §UI]
- [x] CHK010 Is the recoverable message owned by the shell, with Reset, stated for newer and damaged saves? [US2/AC2,
  AC3; Assumptions]
- [x] CHK011 Is every refusal given text the UI announces (no colour-only signal)? [Spec §Replay, invalid actions]

## GLSL 3 portability

- [x] CHK012 Is it stated that no shader changes, so portability is unchanged from R03-G01-07? [plan.md Technical
  Context: "No GLSL change"]

## Determinism

- [x] CHK013 Is the digest's coverage stated, including what is excluded? [FR-004; clarification 2]
- [x] CHK014 Is restore required to be pure (same save, same digest twice)? [US1/AC2]
- [x] CHK015 Is the kept-solution trace tick-independent? [Clarification 4: ticks renumbered 1 … n]
- [x] CHK016 Are clock, random source and device state excluded? [Non-functional guardrails]

## Memory and performance

- [x] CHK017 Is the save size bounded with a measurable limit and a boundary case? [FR-011; Edge Cases: 64 KiB]
- [x] CHK018 Is restore work bounded by arithmetic? [Guardrails: ≤ 100 replays of ≤ 64 actions]
- [x] CHK019 Is the timing target measured locally and not asserted on CI? [SC-006]

## Licensing and originality

- [x] CHK020 Is it stated that no art, model or asset is added and stills come from the GL renderer? [Guardrails;
  SC-008]
- [x] CHK021 Is duplication of shared persistence pieces ruled out? [Spec §Rejection as a duplicate]

## Paid content, privacy and no ads

- [x] CHK022 Is entitlement assigned to the shell's shared purchase controller with nothing added by the game?
  [Overrides: Money; Assumptions; E-15]
- [x] CHK023 Are the forbidden interfaces listed exactly and the scanned folders named? [FR-010; clarification 5]
- [x] CHK024 Is the audit itself required to fail on a seeded violation? [SC-005]
- [x] CHK025 Is the save's content restricted to game facts (no time, identifier, locale, location)? [US5; FR-001]
- [x] CHK026 Is offline completion measurable (100 of 100 with bundled data)? [US4; SC-004; FR-009]

## Testing and evidence

- [x] CHK027 Does each success criterion name a count or an exact comparison? [SC-001 … SC-008] Corrected at
  checklist: SC-008 names its two still pairs and the cross-runtime limit.
- [x] CHK028 Are device-only items separated and tagged after ImplementationLock-100? [Overrides; Exit gates]
- [x] CHK029 Are the evidence types named: command exit (run-check), independent replay proof (kept solutions
  replayed on a fresh play), final render screenshots (PNG with SHA-256), source hash (the commit), simulator result
  (the run log and xcresult), later signed device samples? [Exit gates; quickstart.md]
- [x] CHK030 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates: "proven by a run-check
  attestation with exit 0 (never by a checkbox)"]
