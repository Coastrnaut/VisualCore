# Requirements Quality Checklist: R03-G12-01 — Neon Mosaic Route rules

**Purpose**: Unit tests for the requirements of R03-G12-01, modelled on the rules.md files of R03-G10-01 and
R03-G11-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `TileArrangements` and
`CellGrid.isConnected` lifts and their reuse, licensing, originality, paid content, privacy, no-ads, and testing and
evidence.
**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-22
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (size, walls, δ, source, hues, pinned, budget,
  certifiedImpossible) and the derived arrangements bound? [FR-R03G1201-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 11 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names? [FR-R03G1201-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeTile, lockTile, dimTile, flashBudget, none), with the
  order in which the checks run? [Spec §Replay, invalid actions; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state (arrangement), moves (allowed swaps in `CellGrid.pairs`
  order), rulesID, outcome, and solutions counted per arrangement? [FR-R03G1201-010; decision 8; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted swap and every restart)?
  [FR-R03G1201-009; data-model transitions]

## Clarity
- [x] CHK006 Is the wave step given exactly (from the current square to the unique unlit orthogonal neighbour of hue
  h + δ mod 12, via `HueStep.adding`, neighbours in `CellGrid` order)? [Product meaning; decisions 1, 2, 5;
  FR-R03G1201-005]
- [x] CHK007 Is "solved" defined exactly (every open square lit once, no fork), and is reaching a target square
  explicitly rejected? [FR-R03G1201-007; clarification 5]
- [x] CHK008 Is a fork defined as a failure, with the square and the candidates in `CellGrid` order, and is a tie-break
  in grid order explicitly rejected? [Decisions 1, 6; clarification 1; counterexample 2]
- [x] CHK009 Is the reported failure order fixed (impossible on a certified level, otherwise the first ending along
  the wave: fork, then stall with the count lit)? [Decision 6; data-model MosaicJudgement; research S5]
- [x] CHK010 Is an unknown square defined (any id other than the canonical `r<row>c<column>` of an open square), and is
  an unordered pair normalized to (smaller, larger)? [FR-R03G1201-008; §Replay; §Edge Cases; contract]
- [x] CHK011 Are adjacency (orthogonal only, no diagonal, no wall) and the equal-hue refusal stated, each with its
  reason? [Decisions 3, 4; clarifications 2, 4]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1201-008;
  §Replay, invalid actions; US2]
- [x] CHK013 Do a pinned tile, a non-adjacent pair and an exhausted budget each have an acceptance scenario, and does
  the reversed pair name the same action? [US2 scenarios 1–4]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  repeated commit defined? [FR-R03G1201-009; §Edge Cases]
- [x] CHK015 Are squares, hues and the route required to be readable as text (row and column numbers, hue names and
  `HueGlyph`), with colour never the only cue and no UI in this feature? [§Assumptions; §UI behaviour; plan
  pre-mortem; contract describe(...)]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only, with a canonical encoding through `CanonicalJSON` and a `StableHash`
  fingerprint? [FR-R03G1201-002, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL left to the
  renderer features? [§Replay strategy; FR-R03G1201-012; §UI behaviour]
- [x] CHK018 Does the source's 8-tick hold get an exact, non-waiting meaning? [Decision 7]
- [x] CHK019 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1201-011; SC-R03G1201-001, 008; §Replay]

## Numeric robustness and edge cases
- [x] CHK020 Are these all addressed: a fork before a full route, a lit matching neighbour, repeated hues on large
  boards, a level with no allowed swap, stale ticks, ended levels, a spent budget, restart at the start and overflow?
  [§Edge Cases; counterexamples 1–3]
- [x] CHK021 Is every impossible stored state refused at load with a code, including sizes outside 2 … 6, unsorted or
  outside walls, disconnected or fewer than 2 open squares, δ 0 or 12, a wall source, a hue 12, a pinned list without
  the source, budget 0, the arrangements bound and an impossible flag without any swap? [§Input schema;
  FR-R03G1201-003; data-model]
- [x] CHK022 Is overflow excluded by stated bounds (36 squares, hues 0 … 11, the multinomial compared with its limit
  before every multiplication)? [§Edge Cases; decision 9; plan §Fail-closed paths; contract TileArrangements]
- [x] CHK023 Is the prefix judgement required to be sound on partial arrangements and exact on full ones, with its
  variable order (movable squares, row-major), its domain (sorted distinct movable hues), the decided-squares rule and
  the constraint numbering defined? [FR-R03G1201-007, wording made exact at checklist; research S4; data-model]

## Memory and performance
- [x] CHK024 Are size limits, work per judgement (at most 36 steps of at most 4 neighbour tests), the
  1,000,000-arrangement bound and the digest's 4,096-arrangement limit stated consistently, with timing measured
  rather than asserted? [§Limits; decision 9; plan Technical Context]

## Shared TileArrangements and CellGrid.isConnected lifts and reuse
- [x] CHK025 Are the multiset arrangement count and the region connectivity test required to be game-free,
  documented, baselined and tested `VisualCoreMath` pieces named in the spec, and are `CellGrid`, `HueStep`,
  `HueGlyph`, `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces
  required to be reused without copies? [Spec §Shared code first, lifts named at checklist; FR-R03G1201-004, 005,
  011; §Proposed files; research S1, S2]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G12, and no store listing, ads or data collection each stated? [Assumptions; plan Constitution table]
- [x] CHK027 Is duplication ruled out with named differences from Prism Symphony, Color Alchemy Spires, Gradient
  Locksmith, Phase Prism, the round-two hue games and the route games of other families? [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK028 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G12-04, and device samples after ImplementationLock-100?
  [SC-R03G1201-001…008; plan run-check table; §UI behaviour]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- Three items needed new or corrected text, all on 2026-12-22:
  - CHK023: FR-R03G1201-007 said the wave is "followed while every square it inspects is decided"; it now states the
    plan's rule (every unlit neighbour of the current square decided, pinned or in the prefix) and that nothing is
    refuted from the first square with an undecided unlit neighbour.
  - CHK025: the spec's shared-code list, §Exit gates and §Proposed files left the lifts conditional ("decided at the
    plan", "a helper the plan lifts"); they now name `TileArrangements.count(of:limit:)` and `CellGrid.isConnected`
    (file `CellGrid+Region.swift`), as the plan decided, and CI group c.
  - CHK029: counterexamples 2 and 3 wrote the judgement as `failed(.forked …)` and `failed(.stalled …)`, a name the
    contract does not have; they now use `MosaicJudgement`'s cases and name play's `failedCommit`.
- `/speckit-implement` reads these markers and does not change them.
