# Requirements Quality Checklist: R03-G04-07 — Harmonic Archipelago onboarding, progression and accessibility

**Purpose**: unit tests for the requirements of R03-G04-07, modelled on R03-G03-07's guide.md. Covers:

- completeness;
- UX clarity;
- accessibility;
- GLSL 3 portability;
- determinism;
- memory and performance;
- reuse (the VisualCore lift);
- licensing and originality;
- paid content, privacy and no-ads;
- testing and evidence.

**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-04 under the owner's standing delegation. Where an item failed, the specification or design was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record. Device evidence (signed device samples) is not part of this checklist; it is taken on D1–D3 after
ImplementationLock-100.

## Completeness

- [x] CHK001 Is each of the five contract elements covered by a user story and a functional requirement? The
  elements are the multi-step tutorial, level selection, reliable feedback, reduce flashing and colour-independent
  clues; the first view is the sixth, carried from R03-G04-06. [US1 … US5; FR-001 … FR-012]
- [x] CHK002 Does every check outcome have exactly one sentence? The outcomes are a missed stone, a touched storm, a
  crossing (each with the tick clause under drift), out of moves, impossible and solved. [FR-005; US3 scenarios
  1 … 4; SC-003]
- [x] CHK003 Are the tutorial steps, their conditions and their texts listed exactly, including what counts as a
  move (an accepted tune or set)? [FR-001; US1; Edge cases]
- [x] CHK004 Are the 8 idea-card levels named, and is "shown once" defined by a progress field? [FR-002; data-model
  `ArchipelagoLevelRules`]
- [x] CHK005 Does every invalid action have a typed refusal and a sentence? [Spec §Replay, invalid actions]
- [x] CHK006 Is the persistence boundary with R03-G04-08 stated? [Non-functional guardrails; Edge cases]
- [x] CHK007 Are the lifted VisualCore pieces named as files of this feature? [Spec §Proposed files; plan Summary;
  research D1, D2] The spec names the framing as a proposal and "any other lifted piece"; the plan decides both
  (`SphereFraming` aspect functions, `SurfaceClueUniforms`).

## UX clarity

- [x] CHK008 Is the opening rule stated as a closed formula with its band exception? [FR-003; US2]
- [x] CHK009 Are the three hint levels defined by what each names, with exact texts and the reset rule? [FR-006;
  US3 scenario 5]
- [x] CHK010 Are the place numbering, the tune count, the direction on a two-place mode list and the cost of the
  fastest answer defined? [FR-006, FR-007; Edge cases]
- [x] CHK011 Are the UI sizes quantified (44-point cells, Dynamic Type scaling), and is the list's scroll position
  defined? [Spec §UI]
- [x] CHK012 Is the fallback notice given as exact text, with when it appears? [Edge cases: "Bridge marks need the
  full renderer."]
- [x] CHK013 Is the first view quantified (22 points inside every edge, two phone aspects) and is the reset view
  defined to return to it? [FR-012; US5 scenario 5; clarification 2; SC-008]
- [x] CHK014 Do the status sentences agree between spec and design? [US3; research D5] Corrected at checklist:
  research D5 paraphrased the crossing sentence; it now defers to the exact US3 texts.

## Accessibility

- [x] CHK015 Is every piece of colour-carried information given a clue? The pieces are each bridge's identity, its
  verdict, its stones and the storms. [FR-008; US4 scenarios 1, 2]
- [x] CHK016 Is the clue map injective over (bridge, verdict), and is the storm pattern one that no membrane or stone
  uses? [FR-008; clarification 1; Impossible states]
- [x] CHK017 Are the VoiceOver values specified with exact wording and order for islands? [FR-009; US4 scenario 3;
  clarification 4]
- [x] CHK018 Are the Reduce Flashing and Reduce Motion substitutions defined per cue and per animation, including
  `lockIsland`, the shimmer, the membrane tick and the camera? [FR-010; US5 scenarios 1 … 4; research D8]
- [x] CHK019 Is colour independence defined for the degraded (unlit) path? [Edge cases]
- [x] CHK020 Is the clue cell fixed from scene geometry, so it cannot vanish on a thin membrane? [Clarification 1;
  plan pre-mortem]
- [x] CHK021 Is it defined which setting the clues show during a preview, so pattern and colour never disagree?
  [Clarification 3]

## GLSL 3 portability

- [x] CHK022 Is the shader change limited to GLSL ES 3.00 with no extension, using the shared clue include?
  [Non-functional guardrails; plan Technical Context; contract iOS]
- [x] CHK023 Must "clues off" leave frames bit-identical to R03-G04-05's? [US4 scenario 4; FR-012]
- [x] CHK024 Is CPU–GPU parity bounded (2/255)? [SC-005; Non-functional guardrails]

## Determinism

- [x] CHK025 Does the spec say that no model reads a clock, random source or device state, and that the system flags
  and the view aspect are passed in? [FR-011; Non-functional guardrails; Assumptions] No pseudorandom input exists
  here; the R03-G04-03 curriculum is reused unchanged.
- [x] CHK026 Is the progress encoding canonical, is its digest the same across runtimes, and must the Helix, Ripple
  and Prism digests stay unchanged? [FR-011; SC-007]
- [x] CHK027 Must the first view at an aspect of 1 or wider be bit-equal to the current camera, keeping the
  R03-G04-05 and R03-G04-06 pins? [FR-012; SC-008; Impossible states]

## Memory and performance

- [x] CHK028 Are memory bounds stated for the encoded progress and the list size, with no new GPU buffers, textures
  or meshes? [Non-functional guardrails; plan Technical Context]
- [x] CHK029 Is a hint's cost bounded (one solve within the default budget), and is device timing deferred?
  [Non-functional guardrails]

## Reuse

- [x] CHK030 Are the reused shared pieces and the newly lifted ones listed with their modules? [Key Entities; plan
  Summary; research D1, D2]
- [x] CHK031 Is a copy of shared logic (including the framing) in a game module named both as an impossible state
  and as a rejection condition? [Impossible states; Rejection as a duplicate]
- [x] CHK032 Are the shared-package obligations named? They are the `///` docs, the API baseline, the reference
  regression and the adopters' pins. [Non-functional guardrails; Exit gates; plan Constitution Check]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK033 Are third-party assets, fonts and images excluded? [Non-functional guardrails]
- [x] CHK034 Are entitlement, ads, analytics, accounts and network explicitly left untouched? [Non-functional
  guardrails]

## Edge cases and impossible states

- [x] CHK035 Are the edge cases listed with their outcomes? They cover refused tutorial events, leaving
  mid-tutorial, hints on solved, failed, undecided and unsolvable plays, fixed controls, a two-place mode list,
  malformed progress, the fallback, all levels solved and the three view shapes. [Spec §Edge Cases]
- [x] CHK036 Are the impossible states listed so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK037 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK038 Are all the evidence types named? [SC-001 … SC-008; quickstart]
  - command exit (run-check);
  - independent replay proof (progress replayed from its event list; digests pinned);
  - final render screenshots (clue, celebration and portrait PNGs with SHA-256);
  - source hash (the commit);
  - the simulator result (the run log);
  - later, signed device samples.
- [x] CHK039 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
