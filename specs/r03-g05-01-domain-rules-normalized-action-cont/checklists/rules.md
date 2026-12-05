# Requirements Quality Checklist: R03-G05-01 — Color Alchemy Spires rules

**Purpose**: Unit tests for the requirements of R03-G05-01, modelled on R03-G04-01's rules.md. The areas covered are
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, licensing, originality, paid content, privacy, no-ads, the shared cell grid
and its adoption, and testing and evidence.
**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-04
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all level fields named with ranges (rows, columns, heights, cells, tray, beams, budget, hold,
  certifiedImpossible)? [Spec §Input schema; data-model]
- [x] CHK002 Are the statuses and every rejection reason and cue listed, with the cue of each reason? [Contract;
  data-model; spec §Invalid action, cue mapping added at checklist]
- [x] CHK003 Is the puzzle-contract mapping complete (state, move order, refusals, solved, rulesID)? [FR-R03G0501-010;
  decision "Puzzle contract"]

## Clarity
- [x] CHK004 Is a beam's arrival hue defined exactly: the disc at the beam's height on each crossed cell, travel order,
  rocks and empty heights unchanged, on the shared ring? [FR-R03G0501-006; clarification 1]
- [x] CHK005 Is the exclusion defined exactly: orthogonal neighbours only, same height, equal δ, rocks never
  neighbours, fixed spires included? [FR-R03G0501-007; Edge Cases; clarification 2]
- [x] CHK006 Is the board orientation stated (row 0 north, row beams west to east, column beams north to south) with
  the neighbour and pair order? [Clarification 1; FR-R03G0501-005]
- [x] CHK007 Are move costs, commit outcomes, the single non-solve reason and its order, and failure reasons
  unambiguous? [Decisions; clarification 4; FR-R03G0501-007, 009]
- [x] CHK008 Is the action validation order stated? [FR-R03G0501-008; contract]
- [x] CHK009 Is the relation of tray counts to starting stacks and fixed spires stated? [Clarification 3]

## Input, actions, UX clarity and accessibility
- [x] CHK010 Is every illegal action defined so that it leaves the state unchanged and carries a reason and a cue?
  [Spec §US2; FR-R03G0501-008; §Invalid action]
- [x] CHK011 Are tray exhaustion, a full stack, a fixed spire and the exhausted budget each given an acceptance
  scenario? [Spec §US2 AS1–AS4]
- [x] CHK012 Are status values and each stack required to be describable as text with glyphs, with colour never the
  only cue and no UI in this feature? [Spec §Edge Cases "Accessibility", "Near-similar hues"; Assumptions]

## Determinism and GLSL 3 portability
- [x] CHK013 Is the truth integer-only, with a stated canonical encoding (sorted keys, LF) and stacks never sorted?
  [FR-R03G0501-002; Edge Cases "Order matters"; counterexample 2]
- [x] CHK014 Is the absence of any random source and wall clock stated, with GLSL portability placed in a later
  feature? [Spec §Replay strategy]
- [x] CHK015 Is the win independent of the tick, with the source's 7-tick hold given a non-waiting meaning?
  [Decision "Held for 7 fixed ticks"; FR-R03G0501-007]
- [x] CHK016 Is cross-platform agreement proven by pinned fingerprints, a trace hash and a judgement digest on 3
  platforms, each defined? [FR-R03G0501-011; clarification 5; SC-R03G0501-001, 007]

## Numeric robustness and edge cases
- [x] CHK017 Is each addressed: hue wrap and δ 11, order, lift exposure, rocks, fixed spires, diagonals and heights,
  the empty board, the limits, stale ticks, ended levels, near-similar hues and fake additive mixing? [Spec §Edge
  Cases; counterexamples 1–3]
- [x] CHK018 Is every impossible stored state listed with its refusal? [Spec §Input schema "Impossible states";
  SC-R03G0501-002]

## Memory and performance
- [x] CHK019 Are the size limits, the per-judgement work, the digest's 4,096-board limit and the memory budget stated,
  with timing measured rather than asserted? [Spec §Limits; plan Technical Context, memory budget]

## Shared cell grid and reuse
- [x] CHK020 Is `CellGrid` required to be game-free, documented, baselined and tested in `VisualCoreMath`, and is the
  hue ring required to be reused without a local copy? [FR-R03G0501-004, 005; plan Constitution II]
- [x] CHK021 Is the Colorfall Canyons adoption named (two copies of the neighbour rule) and required to keep every
  stored byte, digest and pin, with a named proof? [FR-R03G0501-005; SC-R03G0501-008; plan §Summary, research D2,
  "host-adopter", "adopter-27/26"]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK022 Is it stated that the rules are original (from the archived design), that premium entitlement comes from
  the shared controller at X-R03-G05, and that there is no store listing, ad or data collection? [Spec §Overrides;
  plan Constitution X, XII]
- [x] CHK023 Is duplication of Prism Symphony, Colorfall Canyons and the wave games ruled out with named differences?
  [Spec §Rejection as a duplicate]

## Testing and evidence
- [x] CHK024 Does each success criterion carry a count or a pass/fail outcome? [SC-R03G0501-001…008]
- [x] CHK025 Are the evidence types named: run-check exits, an independent evaluation, pinned fingerprints, trace hash
  and judgement digest, simulator result bundles and the API baseline? Frames and device samples do not apply; GL
  screenshots belong to R03-G05-04 and later. [Plan §Tests and commands; spec §UI behaviour]
- [x] CHK026 Is a false green from a checkbox ruled out (ticks need reproduced proof)? [This file's ownership note]

## Consistency
- [x] CHK027 Do the spec, contract and data model agree on names, ranges, hold 7, reasons, cues and reason codes?
  [Contract; data-model]
- [x] CHK028 Is the target placed in the existing package and covered by the existing CI job without a filter, and is
  Colorfall Canyons' id right (R02-G05)? [FR-R03G0501-012; plan §Summary, spec corrected at plan]

## Notes
- One item (CHK002) needed spec text: the cue of each rejection reason, added to §Invalid action on 2026-12-04.
- `/speckit-implement` reads these markers and does not change them.
