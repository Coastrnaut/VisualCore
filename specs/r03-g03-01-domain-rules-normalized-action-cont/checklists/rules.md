# Requirements Quality Checklist: R03-G03-01 — Prism Symphony rules

**Purpose**: Unit tests for the requirements of R03-G03-01, modelled on R03-G02-01's rules.md. The areas covered are
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism
(including pseudorandomness), numeric robustness, memory, performance, licensing, originality, paid content, privacy,
no-ads, the shared kernel, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all level fields named with ranges (prisms, voices, junctions, neighbour pairs, budget, hold)?
  [Spec §Input schema; data-model]
- [x] CHK002 Are the statuses and every rejection reason and cue listed? [Contract; data-model]
- [x] CHK003 Is the puzzle-contract mapping complete (state, move order, wrap, solved, rulesID)? [FR-R03G0301-010;
  clarifications; research D8]

## Clarity
- [x] CHK004 Is the hue of every voice position exact (source at k = 0, running sum, reduction mod 12)?
  [Clarification 1; FR-R03G0301-005]
- [x] CHK005 Is chord matching exact: six named interval sets, fixed root versus any root, set equality without voice
  order, repeated hues never sounding? [Clarification 2; FR-R03G0301-006; Edge Cases]
- [x] CHK006 Is the neighbour exclusion exact, including the pairs implied by shared prisms and their order?
  [Clarification 3; second pass 2–3; FR-R03G0301-007]
- [x] CHK007 Are move costs, commit outcomes, the single non-solve reason and failure reasons unambiguous?
  [Clarifications 4, 7; second pass 4; contract §Action rules]
- [x] CHK008 Is the action validation order stated? [FR-R03G0301-008; contract]

## Input, actions, UX clarity and accessibility
- [x] CHK009 Is every illegal action defined so that it leaves the state unchanged and carries a reason and a cue?
  [Spec §US2; FR-R03G0301-008]
- [x] CHK010 Are wrapping prism turns and fixed prisms each given an acceptance scenario? [Spec §US2 AS1, AS2]
- [x] CHK011 Are hue names, glyph codes and status values required to be describable as text, with colour never the
  only cue and no UI in this feature? [Clarification 6; FR-R03G0301-004; Edge Cases "Accessibility"]

## Determinism, pseudorandomness and GLSL 3 portability
- [x] CHK012 Is truth integer-only in Z_12 with a stated canonical encoding (sorted keys, LF)? [FR-R03G0301-002, 005;
  research D6]
- [x] CHK013 Is the absence of any random source and clock stated, and is GLSL portability placed in a later feature?
  [Spec §Replay strategy]
- [x] CHK014 Is the win independent of the commit tick, with the source's 5-tick hold given a non-waiting meaning?
  [FR-R03G0301-007; clarification 5]
- [x] CHK015 Is cross-platform agreement proven by pinned fingerprints and a judgement digest on 3 platforms?
  [SC-R03G0301-001, 007]

## Numeric robustness and edge cases
- [x] CHK016 Is each addressed: hue wrap, prism wrap, augmented symmetry, repeated hues at a junction, a path through
  a prism twice, near-similar hues, the limits, stale ticks and ended levels? [Spec §Edge Cases]
- [x] CHK017 Are negative transfers and values outside 0 … 11 defined for the shared kernel (failable and wrapping
  initialisers)? [Plan §Fail-closed paths; contract]

## Memory and performance
- [x] CHK018 Are the size limits, the judgement cost bound, the digest's setting limit and the memory budget stated,
  with timing measured rather than asserted? [Spec §Limits, corrected at checklist; plan]

## Shared kernel and reuse
- [x] CHK019 Is the shared kernel required to be game-free, documented, baselined and tested, in a named module?
  [FR-R03G0301-004; plan Constitution II; second pass 1]
- [x] CHK020 Is the decision to fix the ring at 12 justified against the catalogue? [Second pass 1; research D1]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK021 Is it stated that the rules are original (from the archived design), that chord shapes are standard
  facts, that premium entitlement comes from the shared controller at X-R03-G03, and that there is no store listing,
  ad or data collection? [Spec §Overrides; plan Constitution X, XII]
- [x] CHK022 Is duplication of Harmonic Helix, Ripple Clockwork, Hue Compass and the later chromatic games ruled out
  with named differences? [Spec §Rejection as a duplicate]

## Testing and evidence
- [x] CHK023 Does each success criterion carry a count or a pass/fail outcome? [SC-R03G0301-001…008]
- [x] CHK024 Are the evidence types named: run-check exits, an independent brute force (replay proof), pinned
  fingerprints and the judgement digest (source hashes), simulator result bundles and the API baseline? Frames and
  signed device samples do not apply to this kernel. [Plan §Tests and commands]
- [x] CHK025 Is a false green from a checkbox ruled out (ticks need reproduced proof)? [This file's ownership note]

## Consistency
- [x] CHK026 Do the spec, contract and data model agree on names, ranges, hold 5, the six chord kinds and reason
  codes? [Contract; data-model]
- [x] CHK027 Is the target placed in the existing package and covered by the existing CI jobs? [FR-R03G0301-012; plan
  §Summary; research audit]

## Notes
- One item (CHK018) needed spec text: the judgement digest's 4,096-setting limit, added to §Limits on 2026-12-03.
- `/speckit-implement` reads these markers and does not change them.
