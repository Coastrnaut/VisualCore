# Requirements Quality Checklist: R03-G09-01 — Polar Waveglass rules

**Purpose**: Unit tests for the requirements of R03-G09-01, modelled on R03-G08-01's rules.md. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the shared profile lift and its reuse, licensing, originality, paid content,
privacy, no-ads, and testing and evidence.
**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-11
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (base, lenses with petals, allowed petals,
  amplitude, allowed amplitudes, twist and twist-adjustable flag, gates, shards, budget, certifiedImpossible)?
  [FR-R03G0901-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 17 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names? [FR-R03G0901-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeDial, lockDial, flashBudget, none), with the order
  in which the checks run? [Spec §Invalid action, order added at checklist; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state, moves, rulesID, outcome, and the uniqueness consequence
  of swappable lenses? [FR-R03G0901-010; clarification 5; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted dial step and every restart)?
  [FR-R03G0901-009; data-model transitions]

## Clarity
- [x] CHK006 Is the rim formula given exactly, with the 24 pinned table values and the twist's form (argument shift,
  not rotation)? [Product meaning; decision 2; clarification 1; FR-R03G0901-004]
- [x] CHK007 Is a crest defined by strict comparison with both cyclic neighbours, with flat tops explicitly not
  crests? [Decision 4; §Edge Cases]
- [x] CHK008 Are "crest at gate", "inside window" (inclusive) and "shard crossed" (swept interval meets band,
  inclusive) defined without tolerance? [Decisions 5, 6; FR-R03G0901-007; §Edge Cases]
- [x] CHK009 Is the reported failure order fixed (gates in order: missed then outside window; stray crests by spoke;
  shards in stored order; impossible on a certified level)? [Decision 8; data-model PolarJudgement]
- [x] CHK010 Is an unknown control id defined (any id other than the three dial ids of an existing lens)? [Spec
  §Invalid action, added at checklist; clarification 3]
- [x] CHK011 Are the twist dial's wrap (ring of 24) and the petal and amplitude dials' wraps (cyclic over their sorted
  allowed lists) stated? [§Edge Cases; FR-R03G0901-005; US2 AS1]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G0901-008;
  §Invalid action; US2]
- [x] CHK013 Do a wrapping twist step, a fixed dial and an exhausted budget each have an acceptance scenario?
  [US2 AS1–AS3]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  step that makes the rim cross a shard defined? [FR-R03G0901-009; clarification 2; §Edge Cases]
- [x] CHK015 Are radii, crests, gates and shards required to be readable as text, with colour never the only cue and
  no UI in this feature? [Assumptions; §UI behaviour]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only (pinned table derived from `HarmonicKernel`, no platform cosine, no floating
  point), with a canonical encoding through `CanonicalJSON` and a `StableHash` fingerprint? [FR-R03G0901-002, 004,
  012; decision 2]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL left to the
  renderer features? [§Replay strategy; FR-R03G0901-012; §UI behaviour]
- [x] CHK018 Does the source's 8-tick hold get an exact, non-waiting meaning? [Decision 7]
- [x] CHK019 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G0901-011; SC-R03G0901-001, 008; §Replay
  strategy, tick exclusion added at checklist]

## Numeric robustness and edge cases
- [x] CHK020 Are these all addressed: flat tops, phase wrapping, sector 23's wrap, inclusive window and band edges, a
  rim with no crest, stale ticks, ended levels, swappable lenses, a spent budget and overflow? [§Edge Cases;
  counterexamples 1–3]
- [x] CHK021 Is every impossible stored state refused at load with a code, including gates out of order, an inverted
  window, a base too small for its amplitudes (radius floor), the settings bound and an impossible flag without
  adjustable dials? [§Input schema; FR-R03G0901-003; decision 9]
- [x] CHK022 Is overflow excluded by stated bounds (radius at most 511, at most 4 × 24 table terms)? [§Limits; §Edge
  Cases]
- [x] CHK023 Is the prefix judgement required to be sound on partial settings and exact on full ones, with its order
  of variables defined? [FR-R03G0901-007; clarification 3; research W4]

## Memory and performance
- [x] CHK024 Are size limits, work per judgement, the 1,000,000-setting bound and the digest's 4,096-board limit
  stated consistently, with timing measured rather than asserted? [§Limits, adjustable-dial wording corrected at
  checklist; decision 10; plan Technical Context]

## Shared profile and reuse
- [x] CHK025 Is the crest and sweep geometry required to be a game-free, documented, baselined and tested
  VisualCoreMath piece? Are `HarmonicKernel`, `RingTurns`, `CurriculumText.isSlug`, `CanonicalJSON`,
  `SnapshotHistory`, `ReachableDigest` and the puzzle pieces required to be reused without copies?
  [FR-R03G0901-004, 005, 006, 011; plan; research W1, W2, W5, W7]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G09, and no store listing, ads or data collection each stated? [Assumptions "Source provenance"; plan
  Constitution table]
- [x] CHK027 Is duplication ruled out with named differences from Bessel Fountain, Phase Prism, Harmonic Archipelago,
  Harmonic Helix, Ripple Clockwork, the hue games and the round-two pattern games? [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK028 Does each success criterion carry a count or a pass/fail outcome? Are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G09-04, and device samples after ImplementationLock-100?
  [SC-R03G0901-001…008; plan run-check table; §UI behaviour]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result? Do spec, contract
  and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples; contract;
  data-model]

## Notes
- Four items needed new or corrected text, all on 2026-12-11:
  - CHK003: the order of the rejection checks, added to spec §Invalid action and the contract (the order Phase
    Prism's play uses).
  - CHK010: the meaning of an unknown control id, added to spec §Invalid action.
  - CHK019: the play fingerprint excludes the last tick; added to spec §Replay strategy, and the contract corrected
    (it had included the tick).
  - CHK024: §Limits said "at most 8 adjustable" without a reason code; replaced by the settings bound that enforces it.
- `/speckit-implement` reads these markers and does not change them.
