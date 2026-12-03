# Requirements Quality Checklist: R03-G01-09 — Harmonic Helix unit, integration, simulator and shader regression

**Purpose**: unit tests for the requirements of R03-G01-09, modelled on R03-G01-08's persistence.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, and testing and evidence (the archived checklist prompt's list).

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
- [x] CHK002 Is every alteration kind listed and assigned to the suite that detects it? [FR-003; clarification 2]
  Corrected at checklist: the five catalog kinds (Core host), save byte and kept solution (Scene host), golden frame
  and shader source (Experience simulator) named; "the host test applies each of the 9 kinds" corrected.
- [x] CHK003 Is the golden set enumerated (levels, tiers, spin, size, hero) with a count? [FR-004; clarification 1;
  SC-003: 21 frames]
- [x] CHK004 Are the 12 session checkpoints named in order with what each records? [FR-007; clarification 3]
- [x] CHK005 Are the fixture paths and the package resource change named? [Spec §Proposed files] Corrected at
  checklist: `ExperienceTests/Fixtures/golden-frames.json`, `session-transcript.json` and `resources:
  [.copy("Fixtures")]` named.
- [x] CHK006 Are a missing, extra or malformed manifest entry and a missing runtime specified? [Edge Cases;
  data-model.md golden manifest]

## UX clarity and accessibility

- [x] CHK007 Is it stated that the feature changes no interface? [Spec §UI]
- [x] CHK008 Are the accessibility values the session records named (the status element's value, VoiceOver
  increment as an input)? [Clarification 3; FR-007]
- [x] CHK009 Is a refused action required to be announced and to leave the digest unchanged? [Spec §Invalid action]

## GLSL 3 portability

- [x] CHK010 Is it stated that no shader changes and that every shader source is pinned by SHA-256? [Guardrails]
  Corrected at checklist: the GLSL 3 guardrail added.
- [x] CHK011 Is the GPU/CPU tolerance given as a number, not a reference? [FR-005] Corrected at checklist: 2/255 per
  8-bit channel written out.

## Determinism

- [x] CHK012 Are seeds, clock, random source and device state excluded from every check? [FR-012; Guardrails]
- [x] CHK013 Is the solver's work bound quantified and its overrun a named failure? [FR-002] Corrected at checklist:
  the default budget of 1,000,000 judged spiral settings and "undecided fails by level".
- [x] CHK014 Is a tier change required to leave the core digest unchanged? [FR-008; US3/AC2]
- [x] CHK015 Is regeneration of a baseline gated by an explicit switch and never automatic? [FR-006; Impossible
  states]

## Memory and performance

- [x] CHK016 Is the memory bound measurable, relative to cycle 1, and applied only in an isolated process? [FR-009;
  clarification 5; SC-005]
- [x] CHK017 Is "no live GPU object" defined by a readable count? [FR-009] Corrected at checklist: the lit and
  geometry drawings' `gpuParts` are 0.
- [x] CHK018 Are timing limits measured locally and never asserted on CI, with each simulator part under 540 s?
  [Guardrails; Edge Cases]
- [x] CHK019 Are device frame-time and memory items separated after ImplementationLock-100? [SC-008]

## Licensing and originality

- [x] CHK020 Are goldens required to be frames of the code renderer, never stored art? [Guardrails; Constitution IV]
- [x] CHK021 Is re-implementing the solver, renderer, twin or stills comparison ruled out? [Spec §Rejection as a
  duplicate]

## Paid content, privacy and no ads

- [x] CHK022 Is entitlement left with the shared purchase controller and nothing added by the game? [Overrides: Money]
- [x] CHK023 Does the R03-G01-08 privacy audit keep scanning the new Core and Scene sources? [plan.md Constitution
  Check III; FR-R03G0108-010]
- [x] CHK024 Is network use excluded from every check? [Guardrails: "no … network"]

## Testing and evidence

- [x] CHK025 Does each success criterion name a count or an exact comparison? [SC-001 … SC-008]
- [x] CHK026 Are the command's parts and its switches listed consistently in spec, contract and quickstart? [Spec
  §Input schema; contracts/regression.md] Corrected at checklist: the memory part and
  `HARMONIC_HELIX_MEMORY_ISOLATED` added to the spec, with the `TEST_RUNNER_` prefix on the simulator; US5/AC1 names
  the memory part.
- [x] CHK027 Is a part that did not run required to be reported as not run, never as passed? [Edge Cases; Impossible
  states]
- [x] CHK028 Are the evidence types named: command exit (run-check), independent replay proof (witness replay through
  the core and re-solve), final render screenshots (golden stills), source hash (pinned shader digests and the
  commit), simulator result (run log and xcresult), later signed device samples? [Exit gates; quickstart.md]
- [x] CHK029 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates] Corrected at checklist: "proven
  by a run-check attestation with exit 0 (never by a checkbox)" added.

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
