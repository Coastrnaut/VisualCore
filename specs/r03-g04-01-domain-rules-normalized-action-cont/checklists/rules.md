# Requirements Quality Checklist: R03-G04-01 — Harmonic Archipelago rules

**Purpose**: Unit tests for the requirements of R03-G04-01, modelled on R03-G03-01's rules.md. The areas covered are
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism
(including pseudorandomness), numeric robustness, memory, performance, licensing, originality, paid content, privacy,
no-ads, the shared pieces and their adoption, and testing and evidence.
**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-04
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all level fields named with ranges (islands, bridges, stones, volumes, clearance, drift, budget,
  hold)? [Spec §Input schema; data-model]
- [x] CHK002 Are the statuses and every rejection reason and cue listed? [Contract; data-model]
- [x] CHK003 Is the puzzle-contract mapping complete (state, move order, wrap, solved, rulesID)? [FR-R03G0401-010;
  clarification 7]

## Clarity
- [x] CHK004 Is every bridge sample exact: rounded base line, the modes measured from their own island's end, anchors
  at samples 0 and M, Q30 rounding half away from zero? [Clarifications 1–2; second pass 2, 5; FR-R03G0401-006]
- [x] CHK005 Is the standing mode's reduction to two kernel terms stated with its tick, frequency, amplitude and phases?
  [Clarification 2; second pass 5; FR-R03G0401-004; research D1]
- [x] CHK006 Are stone passes, volume contacts and the clearance test defined on segments, with "uncertain" always
  against the player, the pair order and the shared-island exemption? [Clarification 5; second pass 1, 4]
- [x] CHK007 Are move costs, commit outcomes, the single non-solve reason with its tick, and failure reasons
  unambiguous? [Clarifications 3, 6; FR-R03G0401-007]
- [x] CHK008 Is the action validation order stated? [FR-R03G0401-008; contract]

## Input, actions, UX clarity and accessibility
- [x] CHK009 Is every illegal action defined so that it leaves the state unchanged and carries a reason and a cue?
  [Spec §US2; FR-R03G0401-008]
- [x] CHK010 Are mode wrap, phase wrap and fixed islands each given an acceptance scenario? [Spec §US2 AS1–AS3]
- [x] CHK011 Are status values and each island's mode and phase required to be describable as text, with colour never
  the only cue and no UI in this feature? [Spec §Edge Cases "Accessibility"; Assumptions]

## Determinism, pseudorandomness and GLSL 3 portability
- [x] CHK012 Is the truth integer-only, with a stated canonical encoding (sorted keys, LF) and integer phases mod
  65,536? [FR-R03G0401-002; Edge Cases "Phase wrap"; counterexample 1]
- [x] CHK013 Is the absence of any random source and wall clock stated, with the membrane clock as level ticks 0 … 6
  and GLSL portability placed in a later feature? [Spec §Replay strategy]
- [x] CHK014 Is the win independent of the commit tick, with the source's 7-tick hold given a non-waiting meaning?
  [Clarification 4; FR-R03G0401-007]
- [x] CHK015 Is cross-platform agreement proven by pinned fingerprints, a trace hash and a judgement digest on 3
  platforms? [FR-R03G0401-011; SC-R03G0401-001, 007]

## Numeric robustness and edge cases
- [x] CHK016 Is each addressed: phase and mode wrap, pinned ends, grazing contact, tunnelling, singular derivative,
  shared islands, reversed bridges, two stones on one segment, the limits, stale ticks and ended levels?
  [Spec §Edge Cases; "two stones on one segment" added at checklist]
- [x] CHK017 Is it stated why every `Segment3` and every kernel term stays in range (coordinate box, displacement
  bound, n ≤ 8, even amplitudes)? [Spec §Input schema; plan §Fail-closed paths]

## Memory and performance
- [x] CHK018 Are the size limits, the per-tick verdict counts, the digest's 4,096-setting limit and the memory budget
  stated, with timing measured rather than asserted? [Spec §Limits; plan Technical Context, memory budget]

## Shared pieces and reuse
- [x] CHK019 Are `GridPoint`, `StandingMode` and `PolylineCourse` required to be game-free, documented, baselined and
  tested in `VisualCoreMath`? [FR-R03G0401-004, 005; plan Constitution II]
- [x] CHK020 Are the Helix and Ripple adoptions required to keep every stored byte, digest, trace hash and pin, with a
  named proof? [FR-R03G0401-005; SC-R03G0401-008; plan §Tests "adopters", "package-delta"]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK021 Is it stated that the rules are original (from the archived design), that standing waves are textbook
  physics, that premium entitlement comes from the shared controller at X-R03-G04, and that there is no store
  listing, ad or data collection? [Spec §Overrides; plan Constitution X, XII]
- [x] CHK022 Is duplication of Harmonic Helix, Ripple Clockwork, Prism Symphony, Lissajous Labyrinth and Wave Knot
  Keeper ruled out with named differences? [Spec §Rejection as a duplicate]

## Testing and evidence
- [x] CHK023 Does each success criterion carry a count or a pass/fail outcome? [SC-R03G0401-001…008]
- [x] CHK024 Are the evidence types named: run-check exits, an independent evaluation (replay proof), pinned
  fingerprints, trace hash and judgement digest (source hashes), simulator result bundles and the API baseline?
  Frames and signed device samples do not apply to this kernel; the GL screenshots belong to R03-G04-04 and later.
  [Plan §Tests and commands; spec §UI behaviour]
- [x] CHK025 Is a false green from a checkbox ruled out (ticks need reproduced proof)? [This file's ownership note]

## Consistency
- [x] CHK026 Do the spec, contract and data model agree on names, ranges, hold 7, segment counts, step counts and
  reason codes? [Contract; data-model]
- [x] CHK027 Is the target placed in the existing package and covered by the existing CI job without a filter?
  [FR-R03G0401-012; plan §Summary]

## Notes
- One item (CHK016) needed spec text: the edge case "two stones on one segment", added to §Edge Cases on 2026-12-04.
- `/speckit-implement` reads these markers and does not change them.
