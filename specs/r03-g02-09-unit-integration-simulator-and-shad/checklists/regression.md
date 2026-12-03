# Requirements Quality Checklist: R03-G02-09 — Ripple Clockwork unit, integration, simulator and shader regression

**Purpose**: unit tests for the requirements of R03-G02-09, modelled on R03-G01-09's regression.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, shared reuse, and testing and evidence.

**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the contract's four elements (compile on all simulators, real game states, goldens, evidence) each
  covered by a story and a requirement? [US1–US5; FR-001, 004, 007, 010, 011]
- [x] CHK002 Is every alteration kind listed and assigned to the suite that detects it? [FR-003; clarification 2;
  research D2]
- [x] CHK003 Is the golden set enumerated (levels, tiers, tick, size, hero, keys) with a count? [FR-004;
  clarification 1; SC-003: 21 frames]
- [x] CHK004 Are the 12 session checkpoints named in order with what each records? [FR-007; clarification 3]
- [x] CHK005 Are the fixture paths and the package resource change named? [Spec §Proposed files; plan Technical
  Context]
- [x] CHK006 Are a missing, extra or malformed manifest entry, a duplicate key and a missing runtime specified?
  [Edge Cases; data-model.md]
- [x] CHK007 Is the witness replay defined as a player would play it? [FR-001] Corrected at checklist: "dial and
  selector moves at ticks 0, 1, 2, …, then a commit" replaces "turns, sets, shifts".

## UX clarity and accessibility

- [x] CHK008 Is it stated that the feature changes no interface? [Spec §UI]
- [x] CHK009 Are the accessibility values the session records named (the status element's value; a VoiceOver
  increment as an input)? [Clarification 3; FR-007]
- [x] CHK010 Is a refused action required to be announced and to leave the digest unchanged? [Spec §Invalid action]

## GLSL 3 portability

- [x] CHK011 Is it stated that no shader changes and that every expanded shader source is pinned? [Guardrails;
  clarification 2: 7 sources]
- [x] CHK012 Are the GPU/CPU tolerance and the parity grid given as numbers? [FR-005] Corrected at checklist: the
  64 × 64 grid and the 24 grids written out next to 2/255 (corrected at analyze from 1/255: the
  R03-G02-05 bound is 2/255).

## Determinism

- [x] CHK013 Are seeds, clock, random source and device state excluded from every check? [FR-012; Guardrails]
- [x] CHK014 Is the solver's work budget quantified and its overrun a named failure? [FR-002: 1,000,000 visited
  search nodes; undecided fails by level]
- [x] CHK015 Is a tier change required to leave the core digest unchanged? [FR-008; US3/AC2]
- [x] CHK016 Is regeneration of a baseline or transcript gated by an explicit switch? [FR-006; Impossible states]

## Memory and performance

- [x] CHK017 Is the memory bound measurable, relative to cycle 1, and applied only in an isolated process? [FR-009;
  clarification 5; SC-005]
- [x] CHK018 Is "no live GPU object" defined by a readable count? [FR-009: the drawings' `gpuParts` are 0]
- [x] CHK019 Are timing limits measured locally, never asserted on CI, with each simulator run under 540 s?
  [Guardrails; Edge Cases]
- [x] CHK020 Are device frame-time and memory items separated after ImplementationLock-100? [SC-008]

## Licensing and originality

- [x] CHK021 Are goldens required to be frames of the code renderer, never stored art? [Guardrails; Constitution IV]
- [x] CHK022 Is re-implementing the solver, renderer, twin or stills comparison, or copying Helix's pieces, ruled
  out? [Spec §Rejection as a duplicate]

## Paid content, privacy and no ads

- [x] CHK023 Is entitlement left with the shared purchase controller and nothing added by the game? [Overrides: Money]
- [x] CHK024 Does the R03-G02-08 privacy audit keep scanning the new Core and Scene sources? [plan Constitution
  Check III]
- [x] CHK025 Is network use excluded from every check? [Guardrails]

## Shared reuse

- [x] CHK026 Is each shared piece assigned to a module that every caller may depend on (shipped modules return the
  failure and declare the golden set; test-only helpers in VisualCoreTestSupport)? [Clarification 4; plan]
- [x] CHK027 Is "Helix unchanged" measurable? [SC-007] Corrected at checklist: Helix's script tests named next to its
  21 digests, 12 checkpoints and shader pins.
- [x] CHK028 Are the shared-change obligations (`///` docs, API baseline, tests, reference regression) stated?
  [Guardrails; Exit gates]

## Testing and evidence

- [x] CHK029 Does each success criterion name a count or an exact comparison? [SC-001 … SC-008]
- [x] CHK030 Are the command's parts and switches consistent in spec, contract and quickstart? [Spec §Input schema;
  contracts/regression.md] Corrected at plan: the package part removed for Ripple until R03-G02-10.
- [x] CHK031 Is a part that did not run required to be reported as not run, never as passed? [Edge Cases]
- [x] CHK032 Are the evidence types named: command exit (run-check), witness replay and re-solve, golden stills,
  shader pins, simulator result, later device samples? [Exit gates; quickstart.md]
- [x] CHK033 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
