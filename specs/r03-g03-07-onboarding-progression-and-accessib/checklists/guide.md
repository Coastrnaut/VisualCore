# Requirements Quality Checklist: R03-G03-07 — Prism Symphony onboarding, progression and accessibility

**Purpose**: unit tests for the requirements of R03-G03-07, modelled on R03-G02-07's guide.md. Covers:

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
2026-12-04 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is each of the five contract elements covered by a user story and a functional requirement? The
  elements are the multi-step tutorial, level selection, reliable feedback, reduce flashing and colour-independent
  clues. [US1 … US5; FR-001 … FR-010]
- [x] CHK002 Does every check outcome have exactly one sentence? The outcomes are an unsounded chord (with and
  without a fixed root), a linked conflict, out of moves, impossible and solved. [FR-005; US3 scenarios 1 … 4;
  contract table]
- [x] CHK003 Are the tutorial steps, their conditions and their texts listed exactly, including what counts as a
  move (an accepted turn or set)? [FR-001; US1; Edge cases]
- [x] CHK004 Are the 8 idea-card levels named, and is "shown once" defined by a progress field? [FR-002;
  data-model `PrismLevelRules`]
- [x] CHK005 Does every invalid action have a typed refusal and a sentence? [Spec §Replay, invalid actions]
- [x] CHK006 Is the persistence boundary with R03-G03-08 stated? [Canonical overrides]
- [x] CHK007 Are the lifted VisualCore pieces named as files of this feature? [Spec §Proposed files; plan research
  D1 … D3] Corrected at checklist: the spec's Proposed files now lists `HueGlyphClue.swift`, `vc/hueclue.glsl` and
  the panel `note`.

## UX clarity

- [x] CHK008 Is the opening rule stated as a closed formula with its band exception? [FR-003; US2]
- [x] CHK009 Are the three hint levels defined by what each names, with exact texts and the reset rule? [FR-006;
  US3 scenario 5; clarification 3]
- [x] CHK010 Are the place numbering, the turn count, the direction on a two-place prism and the cost of the fastest
  answer defined? [Clarification 3; Edge cases; research D7]
- [x] CHK011 Are the UI sizes quantified (44-point cells, Dynamic Type scaling), and is the list's scroll position
  defined? [Spec §UI]
- [x] CHK012 Is the fallback notice given as exact text, with when it appears and when it goes away? [Clarification
  5; contract `PrismComfortMapping.notice`]

## Accessibility

- [x] CHK013 Is every piece of colour-carried information given a clue? The pieces are each voice segment's hue and
  a fixed ring root. [FR-008; US4 scenarios 1, 2]
- [x] CHK014 Is the clue map injective over the 12 hues, and is the root pattern one that no voice uses? [FR-008;
  research D5; Impossible states]
- [x] CHK015 Are the VoiceOver values specified with exact wording and order for rings and prisms? [FR-009; US4
  scenario 3; clarification 4]
- [x] CHK016 Are the Reduce Flashing and Reduce Motion substitutions defined per cue and per animation, including
  `lockPrism`, the wave and the rhythm? [FR-010; clarification 2; US5; research D9]
- [x] CHK017 Is colour independence defined for the degraded (unlit) path? [Edge cases; clarification 5]
- [x] CHK018 Is the clue cell fixed from scene geometry (2 × the tube radius), so it cannot vanish on a thin tube?
  [Clarification 1; plan pre-mortem]

## GLSL 3 portability

- [x] CHK019 Is the shader change limited to GLSL ES 3.00 with no extension, using shared clue includes? [plan
  Technical Context; contract `vc/hueclue.glsl`]
- [x] CHK020 Must "clues off" leave frames bit-identical to R03-G03-05's? [US4 scenario 4; contract iOS]
- [x] CHK021 Is the rounding at an exact half-step defined identically for CPU and GPU? [plan Numeric stability]

## Determinism

- [x] CHK022 Does the spec say that no model reads a clock, random source or device state, and that the system flags
  are passed in? [FR-012; Non-functional guardrails] No pseudorandom input exists here; the R03-G03-03 catalog is
  reused unchanged.
- [x] CHK023 Is the progress encoding canonical, is its digest the same across runtimes, and must the Helix and
  Ripple digests stay unchanged? [FR-011; SC-007]

## Memory and performance

- [x] CHK024 Are memory bounds stated for the encoded progress and the list size, with no new GPU buffers or
  textures? [Non-functional guardrails; plan Technical Context]
- [x] CHK025 Is a hint's cost bounded (one solve within the default budget), and is device timing deferred?
  [Non-functional guardrails]

## Reuse

- [x] CHK026 Are the reused shared pieces and the newly lifted ones listed with their modules? [Canonical overrides;
  plan Summary; research D1 … D3]
- [x] CHK027 Is a copy of shared logic in a game module named both as an impossible state and as a rejection
  condition? [Impossible states; Rejection as a duplicate]
- [x] CHK028 Are the shared-package obligations named? They are the `///` docs, the API baseline, the reference
  regression and the new dependency edge. [Exit gates; plan Constitution Check; research D1]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK029 Are third-party assets, fonts and images excluded? [Non-functional guardrails]
- [x] CHK030 Are entitlement, ads, analytics, accounts and network explicitly left untouched? [Non-functional
  guardrails; canonical overrides]

## Edge cases and impossible states

- [x] CHK031 Are the edge cases listed with their outcomes? They cover refused tutorial events, leaving
  mid-tutorial, hints on solved, failed, undecided and unsolvable plays, a fixed prism, a two-place prism, malformed
  progress, the fallback, a single-hue voice and all levels solved. [Spec §Edge Cases]
- [x] CHK032 Are the impossible states listed so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK033 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK034 Are all the evidence types named? [SC-001 … SC-008; quickstart]
  - command exit (run-check);
  - independent replay proof (progress replayed from its event list; digests pinned);
  - final render screenshots (clue and celebration PNGs with SHA-256);
  - source hash (the commit);
  - the simulator result (the run log);
  - later, signed device samples.
- [x] CHK035 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
