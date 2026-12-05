# Requirements Quality Checklist: R03-G06-01 — Gradient Locksmith rules

**Purpose**: Unit tests for the requirements of R03-G06-01, modelled on R03-G05-01's rules.md. The areas covered are
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, licensing, originality, paid content, privacy, no-ads, the shared drive tree
and its adoption, and testing and evidence.
**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-05
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all level fields named with ranges (sectors, wheels with painting, kind, driver, sign and start, pins,
  budget, hold, certifiedImpossible)? [Spec §Input schema; data-model]
- [x] CHK002 Are the statuses and every rejection reason and cue listed, with the cue of each reason? [Contract;
  data-model; spec §Invalid action, `unknownControl` and `badDirection` named at checklist]
- [x] CHK003 Is the puzzle-contract mapping complete (state of every wheel's offset, move order, refusals, solved,
  rulesID, uniqueness `.goal`)? [FR-R03G0601-010; decision "Puzzle contract"; clarification 5; plan §Certification]

## Clarity
- [x] CHK004 Is a shown hue defined exactly as `hues[w][(p − r_w) mod S]`, with a turn's direction stated?
  [FR-R03G0601-006; decision "Geometry of the truth"]
- [x] CHK005 Is the exclusion defined exactly: radial seam places only, unpinned places only, diagonals and
  same-wheel neighbours never compared? [FR-R03G0601-007; Edge Cases "Exclusion is radial only"]
- [x] CHK006 Is gear propagation stated exactly: drivers nearer the core, never fixed, sign product along the chain,
  one move per turn however many wheels it drags? [Decision "Wheel kinds"; clarification 1; Edge Cases "Gears"]
- [x] CHK007 Are move costs, the commit-only outcome, the single non-solve reason and its order, and failure reasons
  unambiguous? [Decisions "Move cost", "Commit outcome", "Reported reason"; clarifications 2, 3]
- [x] CHK008 Is the action validation order stated? [FR-R03G0601-008; contract]
- [x] CHK009 Is restart's effect on undo and redo stated? [Clarification 4; FR-R03G0601-009; US4]

## Input, actions, UX clarity and accessibility
- [x] CHK010 Is every illegal action defined so that it leaves the state unchanged and carries a reason and a cue?
  [Spec §US2; FR-R03G0601-008; §Invalid action]
- [x] CHK011 Are a geared wheel, the core, a fixed wheel and the exhausted budget each given an acceptance scenario?
  [Spec §US2 AS2–AS4]
- [x] CHK012 Are status values, pins and wheels required to be describable as text with glyphs, with colour never the
  only cue and no UI in this feature? [Spec §Edge Cases "Accessibility", "Near-similar hues"; Assumptions]

## Determinism and GLSL 3 portability
- [x] CHK013 Is the truth integer-only, with a stated canonical encoding (sorted keys, LF) accepted only as canonical
  bytes? [FR-R03G0601-002; spec §Impossible states]
- [x] CHK014 Is the absence of any random source and wall clock stated, with GLSL portability placed in a later
  feature? [Spec §Replay strategy]
- [x] CHK015 Is the win independent of the tick, with the source's 8-tick hold given a non-waiting meaning?
  [Decision "Held for 8 fixed ticks"; FR-R03G0601-007]
- [x] CHK016 Is cross-platform agreement proven by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, each defined? [FR-R03G0601-011; SC-R03G0601-001, 007]

## Numeric robustness and edge cases
- [x] CHK017 Is each addressed: hue wrap and δ 11, offset wrap, gears, fixed wheels, radial-only exclusion,
  handedness, an already open start, the limits, stale ticks, ended levels, near-similar hues and fake additive
  mixing? [Spec §Edge Cases; counterexamples 1–3]
- [x] CHK018 Is every impossible stored state listed with its refusal, including aperiodic paintings and the drive
  tree? [Spec §Input schema "Impossible states"; SC-R03G0601-002]

## Memory and performance
- [x] CHK019 Are the size limits, the per-judgement work, the 12⁵ setting bound, the digest's 4,096-board limit and
  the memory budget stated, with timing measured rather than asserted? [Spec §Limits; plan Technical Context]

## Shared drive tree and reuse
- [x] CHK020 Is `DriveTree` required to be game-free, documented, baselined and tested in `VisualCoreMath`, and are the
  hue ring, `CellGrid` and `RingTurns` required to be reused without local copies? [FR-R03G0601-004, 005, 012; plan
  Constitution II]
- [x] CHK021 Is the Moonlit Mechanism adoption named (its chain walk, direction and turn) and required to keep every
  pin, with a named proof? [Plan §Summary; research; SC-R03G0601-008 corrected at checklist; "host-adopter",
  "adopter-27/26"]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK022 Is it stated that the rules are original (from the archived design), that premium entitlement comes from
  the shared controller at X-R03-G06, and that there is no store listing, ad or data collection? [Spec §Overrides;
  plan Constitution X, XII]
- [x] CHK023 Is duplication of the earlier hue and gear games ruled out with named differences? [Spec §Rejection as a
  duplicate]

## Testing and evidence
- [x] CHK024 Does each success criterion carry a count or a pass/fail outcome? [SC-R03G0601-001…008]
- [x] CHK025 Are the evidence types named: run-check exits, an independent evaluation, pinned fingerprints, readout
  hash and judgement digest, simulator result bundles and the API baseline? Frames and device samples do not apply;
  GL screenshots belong to R03-G06-04 and later. [Plan §Tests and commands; spec §UI behaviour]
- [x] CHK026 Is a false green from a checkbox ruled out (ticks need reproduced proof)? [This file's ownership note]

## Consistency
- [x] CHK027 Do the spec, contract and data model agree on names, ranges, hold 8, reasons, cues and reason codes?
  [Contract; data-model; spec §Invalid action]
- [x] CHK028 Is the target placed in the existing package and covered by the existing CI job without a filter, with
  FR-R03G0601-012 and SC-R03G0601-008 agreeing on the one VisualCore addition? [FR-R03G0601-012; SC-R03G0601-008;
  plan §Summary]

## Notes
- Two items needed spec text: CHK002 (`unknownControl` and `badDirection` named in §Invalid action) and CHK021/028
  (SC-R03G0601-008 said the API baseline was unchanged, which contradicted the `DriveTree` lift), both on 2026-12-05.
- `/speckit-implement` reads these markers and does not change them.
