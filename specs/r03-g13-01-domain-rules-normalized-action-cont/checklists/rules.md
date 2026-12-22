# Requirements Quality Checklist: R03-G13-01 — Spectrum Garden rules

**Purpose**: Unit tests for the requirements of R03-G13-01, modelled on the rules.md files of R03-G11-01 and
R03-G12-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `CellGrid.pairs(between:and:)` and
`DialTurn` lifts and their reuse, licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-22
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (size, lamps, flowers, lamp hues, pinned, blooms,
  pattern, panes, budget, certifiedImpossible) and the derived bounds (every bed in a pane, 1 … 5 turnable lamps)?
  [FR-R03G1301-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 13 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names and order? [FR-R03G1301-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeLamp, lockLamp, flashBudget, none), with the order
  in which the checks run? [Spec §Replay, invalid actions; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state (setting), moves (`DialTurn` per turnable lamp, row-major,
  +1 before −1), rulesID, outcome, and solutions counted per setting? [FR-R03G1301-010; decision 7; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted turn and every restart), and does commit
  record nothing in the history? [FR-R03G1301-009; data-model transitions]

## Clarity
- [x] CHK006 Is the mix given exactly (sum mod 12 of lamp hue + pane transfer over the flower's panes, via
  `HueStep.adding`), with the average and the unwrapped sum explicitly rejected? [Decision 1; clarification 2;
  FR-R03G1301-005; counterexample 3]
- [x] CHK007 Is "solved" defined exactly (every marked flower blooms and no unmarked flower blooms), with don't-care
  unmarked flowers explicitly rejected? [Decision 4; clarification 1; FR-R03G1301-007; counterexample 2]
- [x] CHK008 Is a pane defined exactly (one per orthogonally adjacent lamp–flower pair, in `CellGrid.pairs` order),
  with diagonal light, light across soil, per-lamp lenses and per-flower offsets rejected? [Decision 2;
  clarifications 4, 5]
- [x] CHK009 Is the reported failure fixed (impossible on a certified level, otherwise `mismatched` with the closed
  marked and the stray unmarked flowers, each in bed order)? [Decision 5; data-model GardenJudgement; research S5]
- [x] CHK010 Is an unknown lamp defined (any id other than the canonical `r<row>c<column>` of a lamp bed), and is a
  direction other than ±1 refused with its own reason? [FR-R03G1301-008; §Replay; contract]
- [x] CHK011 Is the move one dial step (±1, wrapping 11 ↔ 0), with a set-hue action explicitly rejected?
  [Decision 3; clarification 3; §Edge Cases]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1301-008;
  §Replay, invalid actions; US2]
- [x] CHK013 Do a pinned lamp, an unknown lamp, a bad direction and an exhausted budget each have an acceptance
  scenario? [US2 scenarios]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  repeated commit defined? [FR-R03G1301-009; §Edge Cases]
- [x] CHK015 Are beds, hues, mixes and marks required to be readable as text (row and column numbers, hue names and
  `HueGlyph`, a symbol for the mark), with colour never the only cue and no UI in this feature? [§UI behaviour; plan
  pre-mortem; contract describe(...)]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only, with a canonical encoding through `CanonicalJSON` and a `StableHash`
  fingerprint? [FR-R03G1301-002, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL left to the
  renderer features? [§Replay strategy; FR-R03G1301-012; §UI behaviour]
- [x] CHK018 Does the source's 8-tick hold get an exact, non-waiting meaning? [Decision 6]
- [x] CHK019 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1301-011; SC-R03G1301-001, 008; §Replay]

## Numeric robustness and edge cases
- [x] CHK020 Are these all addressed: the ring wrap at 11 and 0, a one-lamp flower, a two-lamp flower, a forced stray,
  an isolated bed, a start that solves, stale ticks, ended levels, a spent budget, restart at the start and overflow?
  [§Edge Cases; counterexamples 1–3]
- [x] CHK021 Is every impossible stored state refused at load with a code, including sizes outside 2 … 6, unsorted or
  overlapping beds, an isolated bed, a hue or bloom 12, a pinned bed that is no lamp, an empty pattern, a missing or
  extra pane, budget 0, zero or six turnable lamps and a solved start? [§Input schema; FR-R03G1301-003; data-model]
- [x] CHK022 Is overflow excluded by stated bounds (36 beds, hues 0 … 11, each mix built term by term on the ring)?
  [§Edge Cases, wording corrected at checklist; plan §Fail-closed paths]
- [x] CHK023 Is the prefix judgement required to be sound on partial settings and exact on full ones, with its
  variable order (turnable lamps, row-major), its domain (hues 0 … 11), the decided-flowers rule and the constraint
  numbering defined? [FR-R03G1301-007; research S4; contract]

## Memory and performance
- [x] CHK024 Are size limits, work per judgement (at most 4 terms per flower over at most 35 flowers), the
  248,832-setting bound and the digest's 4,096-setting limit stated consistently, with timing measured rather than
  asserted? [§Limits; decision 8; plan Technical Context]

## Shared CellGrid.pairs(between:and:) and DialTurn lifts and reuse
- [x] CHK025 Are the pair filter between two cell sets and the dial step required to be game-free, documented,
  baselined and tested `VisualCoreMath` pieces named in the spec, and are `CellGrid`, `HueStep`, `HueGlyph`,
  `RingTurns`, `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces
  required to be reused without copies? [Spec §Shared code first, lifts named at checklist; FR-R03G1301-004, 010;
  §Proposed files; §Exit gates; research S1, S2]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G13, and no store listing, ads or data collection each stated? [Assumptions; plan Constitution table]
- [x] CHK027 Is duplication ruled out with named differences from Prism Symphony, Color Alchemy Spires, Gradient
  Locksmith, Phase Prism, Neon Mosaic Route and the round-two hue games? [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK028 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G13-04, and device samples after ImplementationLock-100?
  [SC-R03G1301-001…008; plan run-check table; §UI behaviour]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- Two items needed corrected text, both on 2026-12-22:
  - CHK025: the spec's shared-code list, §Exit gates and §Proposed files left the lifts conditional ("any helper",
    "if the plan lifts any", "decided at plan"); they now name `CellGrid.pairs(between:and:)` (`CellGrid+Pairs.swift`)
    and `DialTurn` (`DialTurn.swift`) with their tests, as the plan decided, FR-R03G1301-010 names `DialTurn` as the
    move, and CI names group c.
  - CHK022: §Edge Cases bounded the mix by "4 × (11 + 11) before the remainder", which is not how the plan computes
    it; it now says each mix is built term by term with `HueStep.adding`, every intermediate in 0 … 11.
- `/speckit-implement` reads these markers and does not change them.
