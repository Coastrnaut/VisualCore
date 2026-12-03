# Requirements Quality Checklist: R03-G02-01 — Ripple Clockwork rules

**Purpose**: Unit tests for the requirements of R03-G02-01, modelled on R03-G01-01's rules.md. The areas covered are
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism
(including pseudorandomness), numeric robustness, memory, performance, licensing, originality, paid content, privacy,
no-ads, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all level fields named with units and ranges (gears, dials, ratio selectors, nodes, volumes, budget,
  hold)? [Spec §Input schema; data-model]
- [x] CHK002 Are the statuses and every rejection reason and cue listed? [Contract; data-model]
- [x] CHK003 Is the puzzle-contract mapping complete (state, move order, illegal ratio moves, solved, rulesID)?
  [Spec §FR-R03G0201-010; clarifications second pass; research D7]

## Clarity
- [x] CHK004 Is the position formula exact, covering the cosine phase offset, the ratio frequency, the lift axis, the
  sub-tick form and the Q30 to grid rounding? [Clarifications Q1, Q4; FR-R03G0201-004]
- [x] CHK005 Is the node hit rule exact (5 hold ticks, modulo 512, integer squared distance, order by tick)?
  [Clarifications Q3; FR-R03G0201-005]
- [x] CHK006 Is the sagitta bound given as an integer formula with its depth rule and a stated bound on work (k ≤ 3)?
  [Clarifications second pass; FR-R03G0201-006]
- [x] CHK007 Are move costs, commit outcomes, the single non-solve reason and failure reasons unambiguous?
  [Clarifications Q5 and second pass; contract §Action rules]
- [x] CHK008 Is the action validation order stated? [FR-R03G0201-008; contract]

## Input, actions, UX clarity and accessibility
- [x] CHK009 Is every illegal action defined so that it leaves the state unchanged and carries a reason and a cue?
  [Spec §US2; FR-R03G0201-008]
- [x] CHK010 Is the difference between circular dials (wrap) and bounded ratio selectors (no wrap) stated with an
  acceptance scenario each? [Spec §US2 AS1, AS2]
- [x] CHK011 Are status values and per-node facts required to be describable as text for later UI and VoiceOver, with
  no UI in this feature? [Spec §Edge Cases "Accessibility"; §UI behaviour]

## Determinism, pseudorandomness and GLSL 3 portability
- [x] CHK012 Is truth integer-only, with the platform-independent kernel and a stated encoding (sorted keys, LF)?
  [FR-R03G0201-002, 004; research D2]
- [x] CHK013 Is the absence of any random source and clock stated, and is GLSL portability placed in a later feature?
  [Spec §Replay strategy; corrected at checklist: the sentence was added]
- [x] CHK014 Is the win independent of the commit tick? [FR-R03G0201-007]
- [x] CHK015 Is cross-platform agreement proven by pinned fingerprints and a 512-position trace hash on 3 platforms?
  [SC-R03G0201-001, 007]

## Numeric robustness and edge cases
- [x] CHK016 Is each addressed: phase wrap, ratio ends, a hold wrapping the cycle end, a cusp (zero velocity), grazing
  contact, tunnelling between ticks, a zero-length capsule, the limits, stale ticks, non-divisor step counts?
  [Spec §Edge Cases; counterexample 2]
- [x] CHK017 Do coordinates stay inside the distance function's 1,000,000 limit by construction (|x|, |y|, |z| ≤
  262,144)? [Clarifications Q1]

## Memory and performance
- [x] CHK018 Are the size limits, the judgement cost bound and the memory budget stated, with timing measured rather
  than asserted? [Spec §Limits; plan §Technical Context, §Parallel work]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK019 Is it stated that the rules are original (from the archived design), that premium entitlement comes from
  the shared controller at X-R03-G02, and that there is no store listing, ad or data collection? [Spec §Overrides;
  plan Constitution X, XII]
- [x] CHK020 Is duplication of Harmonic Helix ruled out with named differences? [Spec §Rejection as a duplicate]

## Testing and evidence
- [x] CHK021 Does each success criterion carry a count or a pass/fail outcome? [SC-R03G0201-001…008]
- [x] CHK022 Are the evidence types named: run-check exits, a dense brute-force reference (independent replay),
  pinned fingerprints and trace hashes (source hashes) and simulator result bundles? Frames and signed device samples
  do not apply to this kernel. [Plan §Tests and commands]
- [x] CHK023 Is a false green from a checkbox ruled out (ticks need reproduced proof)? [This file's ownership note]

## Consistency
- [x] CHK024 Do the spec, contract and data model agree on names, ranges, hold 5, cycle 512 and reason codes?
  [Contract; data-model]
- [x] CHK025 Is the target placed in the existing package and covered by the existing CI job? [FR-R03G0201-012; plan
  §Summary; research audit]

## Notes
- One item (CHK013) needed spec text, added to §Replay strategy on 2026-12-03.
- `/speckit-implement` reads these markers and does not change them.
