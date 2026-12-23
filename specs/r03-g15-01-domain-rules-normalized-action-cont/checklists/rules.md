# Requirements Quality Checklist: R03-G15-01 — Interference Orchard rules

**Purpose**: Unit tests for the requirements of R03-G15-01, modelled on the rules.md files of R03-G13-01 and
R03-G14-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `CyclicProfile.weightedSum` and
`GridPoint.manhattanDistance` lifts and their reuse, licensing, originality, paid content, privacy, no-ads, and testing
and evidence.
**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-22
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (grid, emitter cells, powers, phases, pinned, spot
  cells, growth flags, wave number, light threshold, scorch cap, budget, certifiedImpossible) and the derived bounds
  (1 … 4 emitters, 1 … 3 turnable, 1 … 12 spots with at least one growth spot, distinct cells)? [FR-R03G1501-001;
  Spec §Input schema; data-model]
- [x] CHK002 Are all 12 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names and order? [FR-R03G1501-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeDial, lockDial, bumpStop, flashBudget, none), with
  the order in which the checks run? [Spec §Replay, invalid actions; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state (setting), moves (`DialTurn`, control 2k power and
  2k + 1 phase, power before phase, +1 before −1, turns past a stop left out), rulesID and outcome?
  [FR-R03G1501-010; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted turn and every restart), and does commit
  record nothing in the history? [FR-R03G1501-009; data-model transitions]

## Clarity
- [x] CHK006 Is the intensity given exactly (Σ p · C[(k · d + 2φ) mod 24] from the pinned table, d the Manhattan
  distance), with no second table, float sine or time dependence? [Decisions 1, 2; clarification 1;
  FR-R03G1501-004, 005]
- [x] CHK007 Are the three spot states given exactly with inclusive bounds (scorched above S, lit at T … S, dark below
  T), a scorched spot reported only as scorched, and the scorch cap applying to every spot? [Decisions 3, 4;
  clarifications 2, 3; §Edge Cases]
- [x] CHK008 Is "solved" defined exactly (no spot scorched, every growth spot lit, every dormant spot dark), depending
  only on the setting, with the 6-tick hold explained as holding by construction? [Decision 6; FR-R03G1501-007]
- [x] CHK009 Is the reported failure fixed (impossible on a certified level, otherwise `unripe` with scorched, unlit
  and woken spots, each sorted by spot index)? [Decision 5; §Edge Cases; data-model]
- [x] CHK010 Is an unknown dial defined (any id other than a canonical `a<k>` or `p<k>` of an emitter of the level),
  and is a direction other than ±1 refused with its own reason? [FR-R03G1501-008; §Replay; contract]
- [x] CHK011 Is the move one dial step (phase wraps 11 ↔ 0, power stops at 0 and 3 with `powerStop`), and is an off
  emitter's phase turn defined (accepted, costs a move, changes no intensity)? [Clarification 4; §Edge Cases]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1501-008;
  §Replay, invalid actions; US2]
- [x] CHK013 Do a pinned emitter, an unknown dial, a power stop and an exhausted budget each have an acceptance
  scenario? [US2 scenarios]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  repeated commit defined? [FR-R03G1501-009; §Edge Cases]
- [x] CHK015 Are spots and emitters required to be readable as text (numbers and a symbol per state: lit, dark,
  scorched; growth or dormant), with colour never the only cue and no UI in this feature? [§UI behaviour; plan
  pre-mortem; contract describe(...)]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only, with a canonical encoding through `CanonicalJSON` and a `StableHash`
  fingerprint? [FR-R03G1501-002, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL and the beams'
  animation left to the renderer features? [§Replay strategy; FR-R03G1501-012; §UI behaviour; decision 1]
- [x] CHK018 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1501-011; §Replay; contract §Texts]

## Numeric robustness and edge cases
- [x] CHK019 Are these all addressed: the phase wrap, the power stops, an off emitter, k · d beyond 24, both threshold
  bounds, intensities far below zero, a scorched spot also below other bounds, a solved start, stale ticks, ended
  levels, a spent budget, restart at the start and overflow? [§Edge Cases; counterexamples 1–3]
- [x] CHK020 Is every impossible stored state refused at load with a code, including a grid side 0 or 9, five
  emitters, power 4, phase 12, no or four turnable emitters, a piece outside the grid, two pieces on one cell, no
  growth spot or 13 spots, wave number 0 or 7, T above S, budget 0 and a solved start? [§Input schema;
  FR-R03G1501-003; US1 scenario 2; data-model]
- [x] CHK021 Is overflow excluded by stated bounds (distance at most 14, index at most 106, intensity at most
  4 · 3 · 16 = 192)? [§Edge Cases; plan §Fail-closed paths]
- [x] CHK022 Is the constraint form defined: variable order (turnable emitters), domain (48 values 12 · power +
  phase), judgement only of full settings, constraint numbering 0 scorched, 1 unlit, 2 woken, and never refuting a
  solving setting? [FR-R03G1501-007; research S3; contract]

## Memory and performance
- [x] CHK023 Are size limits, work per judgement (at most 12 spots of at most 4 terms), the 110,592-setting bound and
  the digest's 4,096-setting limit stated consistently, with timing measured rather than asserted? [§Limits;
  decision 8; plan Technical Context]

## Shared CyclicProfile.weightedSum and GridPoint.manhattanDistance lifts and reuse
- [x] CHK024 Are the weighted table sum and the Manhattan distance required to be game-free, documented, baselined and
  tested `VisualCoreMath` pieces named in the spec, and are `CyclicProfile.cosineTable`, `RingTurns`, `DialTurn`,
  `GridPoint`, `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces
  required to be reused without copies? [Spec §Shared code first, lifts named at checklist; FR-R03G1501-004, 010;
  §Proposed files; §Exit gates; research S1, S2]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK025 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G15, and no store listing, ads or data collection each stated? [Canonical overrides; Assumptions; plan
  Constitution table]
- [x] CHK026 Is duplication ruled out with named differences from Spectrum Garden, Surface Sonata, Polar Waveglass,
  Sinewave Sculptor, Standing Wave Garden, Phase Prism, Ripple Clockwork, Bessel Fountain, Harmonic Helix and Harmonic
  Archipelago, with the travel-dependent phase as the one unique mechanic? [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK027 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G15-04, and device samples after ImplementationLock-100?
  [SC-R03G1501-001…008; plan run-check table; §UI behaviour]
- [x] CHK028 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- One item needed corrected text on 2026-12-22:
  - CHK024: the spec's shared-code list, §Exit gates and §Proposed files left the lifts conditional ("the plan
    decides", "if any", "any VisualCoreMath lift"); they now name `CyclicProfile.weightedSum`
    (`CyclicProfile+WeightedSum.swift`) and `GridPoint.manhattanDistance` (`GridPoint+Distance.swift`) with their
    tests, as the plan decided, and CI names group c.
- `/speckit-implement` reads these markers and does not change them.
