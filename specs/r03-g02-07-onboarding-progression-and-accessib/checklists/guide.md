# Requirements Quality Checklist: R03-G02-07 — Ripple Clockwork onboarding, progression and accessibility

**Purpose**: unit tests for the requirements of R03-G02-07, modelled on R03-G01-07's guide.md. Covers:

- completeness;
- UX clarity;
- accessibility;
- GLSL 3 portability;
- determinism (pseudorandom and otherwise);
- memory and performance;
- reuse (the VisualCore lift);
- licensing and originality;
- paid content, privacy and no-ads;
- testing and evidence.

**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are all five contract elements (multi-step tutorial, level selection, reliable feedback, reduce
  flashing, colour-independent clues) each covered by a user story and a functional requirement? [US1 … US5;
  FR-001 … FR-010]
- [x] CHK002 Is every check outcome (missed node, touched capsule, out of moves, impossible, solved) given one
  sentence? [FR-005; US3 scenarios 1 … 4; research D6]
- [x] CHK003 Are the tutorial steps, their conditions and their texts listed exactly, including that a shift is a
  move? [FR-001; US1; Edge cases]
- [x] CHK004 Are the 8 idea-card levels named, and is "shown once" defined by a progress field? [FR-002; data-model
  `cards`]
- [x] CHK005 Is every invalid action given a typed refusal and a sentence? [Spec §Replay, invalid actions]
- [x] CHK006 Is the persistence boundary with R03-G02-08 stated? [Canonical overrides; clarifications 5, 11]

## UX clarity

- [x] CHK007 Is the opening rule stated as a closed formula with its band exception? [FR-003; US2]
- [x] CHK008 Are the three hint levels defined by what each names, with exact texts, and when they reset? [FR-006;
  US3 scenario 5; clarifications 6, 9] Corrected at checklist: the hint texts were only in the contract; US3
  scenario 5 now quotes them.
- [x] CHK009 Is the hint for a ratio selector (which has no `set`) defined? [Clarification 6; counterexample 3]
- [x] CHK010 Are the UI sizes quantified (44-point cells, Dynamic Type scaling) and the list's scroll position
  defined? [Spec §UI]

## Accessibility

- [x] CHK011 Is every piece of colour-carried information named, with its clue? [Clarification 1: node vs capsule,
  node order; FR-008]
- [x] CHK012 Are the clue pairs fixed, distinct within a level, and is the capsule pattern unused by nodes? [FR-008;
  US4 scenarios 1, 2; Impossible states]
- [x] CHK013 Are VoiceOver labels specified with exact wording for gears, nodes and level cells? [FR-009; US4
  scenario 3; Spec §UI]
- [x] CHK014 Are Reduce Flashing and Reduce Motion substitutions defined per cue, including `lockGear`? [FR-010;
  clarifications 3, 4; US5]
- [x] CHK015 Is colour independence defined for the degraded (unlit) path too? [Edge cases; research D5]
- [x] CHK016 Is the clue cell size fixed per part from geometry, so it cannot vanish on small nodes? [Clarification
  8; research D5]

## GLSL 3 portability

- [x] CHK017 Is the shader change limited to GLSL ES 3.00 with no extension, using the shared clue include?
  [Non-functional guardrails; plan Technical Context]
- [x] CHK018 Is "clues off" required to leave frames bit-identical to R03-G02-05? [US4 scenario 4; contract iOS]

## Determinism

- [x] CHK019 Is it stated that no model reads a clock, random source or device state, and that system flags are
  passed in? [FR-012; Non-functional guardrails] No pseudorandom input exists here; the catalog seed of R03-G02-03
  is reused unchanged.
- [x] CHK020 Is the progress encoding canonical and its digest cross-runtime, and is Helix's byte form preserved?
  [FR-011; clarification 5; SC-007]

## Memory and performance

- [x] CHK021 Are memory bounds stated (encoded progress, list size, no new GPU buffers, D3 caps)? [Non-functional
  guardrails; clarification 11; plan Technical Context]
- [x] CHK022 Is the hint's cost bounded (one solve within the default budget) and device timing deferred?
  [Non-functional guardrails; research D7]

## Reuse

- [x] CHK023 Are the lifted shared pieces listed, with their modules and the Helix adoption rule? [Canonical
  overrides; clarification 7; plan Summary; research D1 … D3]
- [x] CHK024 Is a copy of shared logic in a game module named as an impossible state and a rejection condition?
  [Impossible states; Rejection as a duplicate]
- [x] CHK025 Are the shared-package obligations named (`///` docs, API baseline, reference regression)? [Exit gates;
  plan Constitution Check]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK026 Are third-party assets, fonts and images excluded? [Non-functional guardrails]
- [x] CHK027 Are entitlement, ads, analytics, accounts and network explicitly untouched? [Non-functional guardrails;
  canonical overrides]

## Edge cases and impossible states

- [x] CHK028 Are the edge cases listed with outcomes (refused tutorial events, leaving mid-tutorial, hints on
  solved, failed, undecided and unsolvable plays, malformed progress, fallback clues, one-node levels, all solved)?
  [Spec §Edge Cases]
- [x] CHK029 Are the impossible states listed so tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK030 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK031 Are all the evidence types named? [SC-001 … SC-008; quickstart]
  - command exit (run-check);
  - independent replay proof (progress replayed from its event list; digests pinned);
  - final render screenshots (clue and celebration PNGs with SHA-256);
  - source hash (the commit);
  - the simulator result (the run log);
  - later, signed device samples.
- [x] CHK032 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
