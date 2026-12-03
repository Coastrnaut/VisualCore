# Requirements Quality Checklist: R03-G01-07 — Harmonic Helix onboarding, progression and accessibility

**Purpose**: unit tests for the requirements of R03-G01-07, modelled on R03-G01-06's interaction.md. Covers:

- completeness;
- UX clarity;
- accessibility;
- GLSL 3 portability;
- determinism (pseudorandom and otherwise);
- memory and performance;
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
- [x] CHK002 Is every status kind given a sentence? [FR-005] Corrected at checklist: `solved` and
  `failed(impossible)` had no sentence; both were added.
- [x] CHK003 Are the tutorial steps, their conditions and their texts listed exactly? [FR-001; US1]
- [x] CHK004 Are the idea-card levels named, and is "shown once" defined by a progress field? [FR-002; data-model
  `cards`]
- [x] CHK005 Is every invalid action given a typed refusal and a sentence? [Spec §Replay, invalid actions] Corrected
  at checklist: the acknowledge and solved-hint refusals had no sentence; "Nothing to acknowledge." and "The braid is
  solved." were added.
- [x] CHK006 Is the persistence boundary with R03-G01-08 stated? [Canonical overrides; clarification 5]

## UX clarity

- [x] CHK007 Is the opening rule stated as a closed formula with its band exception? [FR-003; research D5]
- [x] CHK008 Are the three hint levels defined by what each names, and when they reset? [FR-006; research D6]
- [x] CHK009 Is the position of the level list on display defined? [Spec §UI] Corrected at checklist: the list
  scrolls to the last opened level (or level 1).
- [x] CHK010 Are the UI sizes quantified (44-point cells, Dynamic Type scaling)? [Spec §UI]

## Accessibility

- [x] CHK011 Is the clue for each spiral fixed and distinct, with its darkening amount? [FR-008; clarification 1]
- [x] CHK012 Is ring order made independent of colour, and is how stated? [Clarification 2; US4 scenario 2]
- [x] CHK013 Are VoiceOver labels specified with exact wording for spirals, rings and level cells? [FR-009; US4
  scenario 3; Spec §UI]
- [x] CHK014 Are Reduce Flashing and Reduce Motion substitutions defined per cue? [FR-010; clarification 4; US5]
- [x] CHK015 Is colour independence defined for the degraded (unlit) path too? [Edge cases; research D3]

## GLSL 3 portability

- [x] CHK016 Is the shader change limited to GLSL ES 3.00 with no extension, using the shared clue include? [Spec
  §Non-functional guardrails; research D2]
- [x] CHK017 Is "clues off" required to leave frames bit-identical to the prior gates? [Research D2; quickstart step 2]

## Determinism

- [x] CHK018 Is it stated that no model reads a clock, random source or device state, and that system flags are
  passed in? [FR-012; Non-functional guardrails] No pseudorandom input exists in this feature; the catalog seeds of
  R03-G01-03 are reused unchanged.
- [x] CHK019 Is the progress encoding canonical (key order, list order, no spaces) and its digest cross-runtime?
  [FR-011; clarification 5; SC-007]

## Memory and performance

- [x] CHK020 Are memory bounds stated (encoded progress, list size, no new GPU buffers)? [Non-functional guardrails;
  plan Technical Context]
- [x] CHK021 Is the hint's cost bounded (one solve within the default budget) and is device timing deferred?
  [Non-functional guardrails; research D6]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK022 Are third-party assets, fonts and images excluded? [Non-functional guardrails]
- [x] CHK023 Are entitlement, ads, analytics, accounts and network explicitly untouched? [Non-functional guardrails;
  canonical overrides]

## Edge cases and impossible states

- [x] CHK024 Are the edge cases listed with outcomes (refused tutorial events, leaving mid-tutorial, hints on
  solved, failed, undecided and unsolvable plays, malformed progress, fallback clues, all solved)? [Spec §Edge Cases]
- [x] CHK025 Are the impossible states listed so tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK026 Is each success criterion tied to a run command? [quickstart.md steps 1 … 4]
- [x] CHK027 Are all the evidence types named? [SC-001 … SC-008; quickstart]
  - command exit (run-check);
  - independent replay proof (progress replayed from its event list; digest pinned);
  - final render screenshots (clue and celebration PNGs with SHA-256);
  - source hash (the commit);
  - the simulator result (the run log);
  - later, signed device samples.
- [x] CHK028 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
