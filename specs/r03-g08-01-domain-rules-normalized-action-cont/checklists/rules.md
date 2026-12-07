# Requirements Quality Checklist: R03-G08-01 — Phase Prism rules

**Purpose**: Unit tests for the requirements of R03-G08-01, modelled on R03-G07-01's rules.md. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the shared optics lift and its reuse, licensing, originality, paid content,
privacy, no-ads, and testing and evidence.
**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-06
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (lanes, layers, chambers with lane, layer, arm,
  phase and adjustable flag, packets with source, harmonic, allowed and beads, traps, budget, certifiedImpossible)?
  [FR-R03G0801-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 20 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names? [FR-R03G0801-003, corrected at checklist; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeDial, lockDial, flashBudget, none)? [Spec §Invalid
  action; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state, moves, rulesID, outcome, and the uniqueness consequence
  of silent chambers? [FR-R03G0801-010; clarification 5; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted dial step and every restart)?
  [FR-R03G0801-009, corrected at checklist; data-model transitions]

## Clarity
- [x] CHK006 Is the coupler given exactly, with q = iᶿ, and are its properties stated: unitary, identity at 0, swap at
  2, and composition by adding phases? [Decision 2; FR-R03G0801-004]
- [x] CHK007 Is the seen phase defined exactly as (harmonic · arm + dial) mod 4, with the effect of one harmonic step
  per arm stated? [Decision 3; FR-R03G0801-005; §Edge Cases]
- [x] CHK008 Are "bead reached" (exactly 1), "trap lit" (> 0) and "in order" (strictly increasing layers) defined
  without tolerance? [Decisions 5, 6; FR-R03G0801-007]
- [x] CHK009 Is the reported failure order fixed (packet order; first dim bead, then first lit trap; impossible on a
  certified level)? [Decision 8; data-model PrismJudgement]
- [x] CHK010 Is an intensity's reported form unambiguous (a numerator over 4^layer, never a decimal)? [§Edge Cases,
  added at checklist; contract OpticsReadout]
- [x] CHK011 Are the harmonic dial's wrap (cyclic over the sorted allowed list) and the phase dial's wrap (ring of 4)
  stated? [Clarification 4; US2 AS1]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G0801-008;
  §Invalid action; US2]
- [x] CHK013 Do a wrapping phase step, a locked control and an exhausted budget each have an acceptance scenario?
  [US2 AS1–AS3]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, and after restart at the start
  defined? [Clarifications 1–3; §Edge Cases, restart at the start added at checklist]
- [x] CHK015 Are beads, traps and intensities required to be readable as text, with colour never the only cue and no
  UI in this feature? [Assumptions; §UI behaviour]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only (Gaussian integers, no floating point), with a canonical encoding through
  `CanonicalJSON` and a `StableHash` fingerprint? [FR-R03G0801-002, 004, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL left to the
  renderer features? [§Replay strategy; FR-R03G0801-012; §UI behaviour]
- [x] CHK018 Does the source's 8-tick hold get an exact, non-waiting meaning? [Decision 7]
- [x] CHK019 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms? [FR-R03G0801-011; SC-R03G0801-001, 008]

## Numeric robustness and edge cases
- [x] CHK020 Are these all addressed: arm 0, split and recombination, a lane with no chamber, a bead in layer 0,
  stale ticks, ended levels, silent chambers, a spent budget and overflow? [§Edge Cases; counterexamples 1–3]
- [x] CHK021 Is every impossible stored state refused at load with a code, including overlapping chambers, a trap on
  a bead, the settings bound and an impossible flag without variables? [§Input schema; FR-R03G0801-003]
- [x] CHK022 Is overflow excluded by stated bounds (each component within 2^8, at most 3 × 24 couplers)? [§Limits;
  §Edge Cases]
- [x] CHK023 Is the prefix judgement required to be sound on partial settings and exact on full ones, with its order
  of variables defined? [FR-R03G0801-007; research P4]

## Memory and performance
- [x] CHK024 Are size limits, work per judgement, the 1,000,000-setting bound and the digest's 4,096-board limit
  stated, with timing measured rather than asserted? [§Limits; decision 9; plan Technical Context]

## Shared optics and reuse
- [x] CHK025 Is the optics arithmetic required to be a game-free, documented, baselined and tested VisualCoreMath
  piece? Are `RingTurns`, `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the
  puzzle pieces required to be reused without copies? [FR-R03G0801-004, 005, 011; plan; research P2, P5, P7]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G08, and no store listing, ads or data collection each stated? [Assumptions "Source provenance"; plan
  Constitution table]
- [x] CHK027 Is duplication ruled out with named differences from Prism Symphony, Harmonic Archipelago, Bessel
  Fountain, Harmonic Helix, Ripple Clockwork, the hue games and the round-two beam games? [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK028 Does each success criterion carry a count or a pass/fail outcome? Are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G08-04, and device samples after ImplementationLock-100?
  [SC-R03G0801-001…008; plan run-check table; §UI behaviour]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result? Do spec, contract and
  data model agree on names, ranges, reasons, cues and codes (SC-002 now requires all 20 codes)?
  [§Certified fixture; §Counterexamples; contract; data-model]

## Notes
- Five items needed new spec text, all added on 2026-12-06:
  - CHK002: FR-003 now lists the data model's 20 reason codes; SC-002 requires one case per code.
  - CHK005: redo clearing, added to FR-009 and the data model.
  - CHK010: intensity as numerator over 4^layer, added to §Edge Cases.
  - CHK014: restart at the start, added to §Edge Cases.
  - CHK021: the `impossibleFlag` load rule, added to the input schema.
- `/speckit-implement` reads these markers and does not change them.
