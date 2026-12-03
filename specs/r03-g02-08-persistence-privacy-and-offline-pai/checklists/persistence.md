# Requirements Quality Checklist: R03-G02-08 — Ripple Clockwork persistence, privacy and offline paid completion

**Purpose**: unit tests for the requirements of R03-G02-08, modelled on R03-G01-08's persistence.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, the shared lift, and testing and evidence.

**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are save, migration, restore, kept solutions, watching, offline completion and the privacy audit each
  covered by a story and a requirement? [US1–US5; FR-001 … FR-010]
- [x] CHK002 Is every field of the save named with its allowed values, including `play.aided`? [FR-001;
  clarifications 2 and 9; data-model.md]
- [x] CHK003 Is every restore refusal named with a typed reason and a stable code? [FR-002; clarification 7; Key
  Entities: Restore refusal]
- [x] CHK004 Are the invalid-request codes complete for every new control (`level.open`, `hint.next`, `watch.*`,
  `settings.*`)? [FR-008; clarification 9: `hint.next` refused `r03-g02.watching`]
- [x] CHK005 Is the list of new and edited files complete and consistent with the plan's agent ownership? [Spec
  §Proposed files; plan.md Summary]
- [x] CHK006 Is the stale-tick case after a restore specified? [Edge Cases]
- [x] CHK007 Is a schema 1 save with a damaged progress specified? [Edge Cases]
- [x] CHK008 Is `hint.next` on an ended play or at the ladder's top specified? [Edge Cases] Corrected at checklist:
  added (accepted, capped at 3, aided kept until another level opens).

## Status validity and the aided rule

- [x] CHK009 Is the valid stored status defined for every status kind (`playing`, `solved`, `blocked node`,
  `blocked volume`, `failed noMovesLeft`, `failed impossible`)? [Clarification 6]
- [x] CHK010 Is the boundary between a blocked status and `failed noMovesLeft` at the last move stated? [Edge Cases:
  "A saved blocked status with every move spent"]
- [x] CHK011 Is the aided flag's lifetime (set at hint level 3, kept by restart and restore, cleared by opening a
  level) specified unambiguously? [Clarification 9; Edge Cases]
- [x] CHK012 Is it stated where the aided flag lives so the restore needs no new shared initializer? [plan.md
  Architecture] Corrected at checklist: the core keeps `aided` as its own Bool, or-ed with the ladder's.

## UX clarity and accessibility

- [x] CHK013 Is what the player sees after a restore defined (same level, settings, moves, status; Undo disabled)?
  [US1; Spec §Replay, invalid actions, UI]
- [x] CHK014 Are the watching controls and their spoken value ("Step p of n") specified? [FR-007; SC-007; Spec §UI]
- [x] CHK015 Is the recoverable message owned by the shell, with Reset, stated for newer and damaged saves? [US2;
  Assumptions; Edge Cases]
- [x] CHK016 Is every refusal given text the UI announces (no colour-only signal)? [Spec §Replay, invalid actions]

## GLSL 3 portability

- [x] CHK017 Is it stated that no shader changes, so portability is unchanged from R03-G02-07? [plan.md Technical
  Context: "No GLSL change"]

## Determinism

- [x] CHK018 Is the digest's coverage stated, including what is excluded, and consistent between FR-004 and
  clarification 2? [FR-004; clarification 2] Corrected at checklist: clarification 2 now names the aided flag.
- [x] CHK019 Is restore required to be pure (same save, same digest twice and across runtimes)? [SC-001]
- [x] CHK020 Is the kept-solution trace tick-independent? [Clarification 4: ticks renumbered 1 … n]
- [x] CHK021 Are clock, random source and device state excluded? [Non-functional guardrails]

## Memory and performance

- [x] CHK022 Is the save size bounded with a measurable limit and a boundary case? [FR-011; Edge Cases: 64 KiB]
- [x] CHK023 Is restore work bounded by arithmetic? [Guardrails: ≤ 100 replays of ≤ 64 actions plus one judge]
- [x] CHK024 Is the timing target measured locally and not asserted on CI? [SC-006]

## Licensing and originality

- [x] CHK025 Is it stated that no art, model or asset is added and stills come from the GL renderer? [Guardrails;
  SC-008]
- [x] CHK026 Is duplication of shared persistence pieces and of Helix's logic ruled out? [Spec §Rejection as a
  duplicate; FR-012]

## Shared lift

- [x] CHK027 Is every lifted piece named with its module, and the game-specific remainder named? [plan.md Summary;
  research D1]
- [x] CHK028 Is Helix's byte stability (save bytes, digests, refusal codes) a stated, measurable condition?
  [FR-012; Guardrails; Exit gates: Helix suites and regression on both runtimes]
- [x] CHK029 Is the shared refusal taxonomy specified with a per-game prefix so both games' codes are fixed?
  [Clarification 7; research D2, D3]
- [x] CHK030 Is the shared audit placed where its denylist never ships in the app? [Clarification 5; research D1]

## Paid content, privacy and no ads

- [x] CHK031 Is entitlement assigned to the shell's shared purchase controller with nothing added by the game?
  [Assumptions: E-15]
- [x] CHK032 Are the forbidden interfaces listed exactly and the scanned folders named? [FR-010; clarification 5]
- [x] CHK033 Is the audit itself required to fail on a seeded violation? [SC-005]
- [x] CHK034 Is the save's content restricted to game facts (no time, identifier, locale, location)? [US5; FR-001]
- [x] CHK035 Is offline completion measurable (100 of 100 with bundled data)? [US4; SC-004; FR-009]

## Testing and evidence

- [x] CHK036 Does each success criterion name a count or an exact comparison? [SC-001 … SC-008]
- [x] CHK037 Are device-only items separated and tagged after ImplementationLock-100? [Exit gates]
- [x] CHK038 Are the evidence types named: command exit (run-check), independent replay proof (kept solutions
  replayed on a fresh play), final render screenshots (PNG with SHA-256), source hash (the commit), simulator result
  (the run log and xcresult), later signed device samples? [Exit gates; quickstart.md]
- [x] CHK039 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates: "proven by a run-check
  attestation with exit 0 (never by a checkbox)"]
- [x] CHK040 Are the counterexamples each tied to a refusal or a drop that a test can observe? [Spec §Counterexamples;
  SC-003; FR-006]
