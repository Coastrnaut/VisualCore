# Requirements Quality Checklist: R03-G14-01 — Surface Sonata rules

**Purpose**: Unit tests for the requirements of R03-G14-01, modelled on the rules.md files of R03-G12-01 and
R03-G13-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `CyclicProfile.harmonicSum` and
`CyclicProfile.descent` lifts and their reuse, licensing, originality, paid content, privacy, no-ads, and testing and
evidence.
**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-22
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (amplitudes, frequencies, phases, pinned, beads,
  cradle starts and lengths, budget, certifiedImpossible) and the derived bounds (1 … 4 patches, 1 … 3 turnable,
  1 … 4 beads)? [FR-R03G1401-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 11 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names and order? [FR-R03G1401-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeDial, lockDial, bumpStop, flashBudget, none), with
  the order in which the checks run? [Spec §Replay, invalid actions; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state (setting), moves (`DialTurn`, control 2k frequency and
  2k + 1 phase, frequency before phase, +1 before −1, turns past a stop left out), rulesID and outcome?
  [FR-R03G1401-010; contract; research S9]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted turn and every restart), and does commit
  record nothing in the history? [FR-R03G1401-009; data-model transitions]

## Clarity
- [x] CHK006 Is the membrane given exactly (height at x = Σ A · C[(f · x + 2φ) mod 24] from the pinned table), with
  no second table or float sine? [Decision 1; FR-R03G1401-004, 005]
- [x] CHK007 Is the roll given exactly (strictly lower neighbour, lower of two, rest on flat or higher, teeter on equal
  drops), with sliding on flats, tie-breaks and the first-lower rule explicitly rejected? [Decisions 2, 3;
  clarifications 1, 2; counterexamples 1, 3]
- [x] CHK008 Is "solved" defined exactly (no teeter, every bead in its cradle, no shared rest), with shared rests and
  blocking beads explicitly rejected? [Decision 4; clarifications 3, 5; FR-R03G1401-007; counterexample 2]
- [x] CHK009 Is the reported failure fixed (impossible on a certified level, otherwise `unsettled` with teetering,
  outside and colliding beads, each in bead order, a teetering bead listed only as teetering)? [Decision 5;
  §Edge Cases; research S5]
- [x] CHK010 Is an unknown dial defined (any id other than a canonical `f<k>` or `p<k>` of a patch of the level), and
  is a direction other than ±1 refused with its own reason? [FR-R03G1401-008; §Replay; contract]
- [x] CHK011 Is the move one dial step (phase wraps 11 ↔ 0, frequency stops at 1 and 4 with `frequencyStop`)?
  [Clarification 4; §Edge Cases]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1401-008;
  §Replay, invalid actions; US2]
- [x] CHK013 Do a pinned patch, an unknown dial, a frequency stop and an exhausted budget each have an acceptance
  scenario? [US2 scenarios]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  repeated commit defined? [FR-R03G1401-009; §Edge Cases]
- [x] CHK015 Are samples, patches, beads and cradles required to be readable as text (sample numbers and a symbol per
  bead state), with colour never the only cue and no UI in this feature? [§UI behaviour; plan pre-mortem; contract
  describe(...)]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only, with a canonical encoding through `CanonicalJSON` and a `StableHash`
  fingerprint? [FR-R03G1401-002, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL left to the
  renderer features? [§Replay strategy; FR-R03G1401-012; §UI behaviour]
- [x] CHK018 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1401-011; §Replay]

## Numeric robustness and edge cases
- [x] CHK019 Are these all addressed: the phase wrap, the frequency stops, flats, equal drops, one lower and one equal
  neighbour, the ring wrap of a roll, wrapping cradles, two beads into one rest, a solved start, stale ticks, ended
  levels, a spent budget, restart at the start and overflow? [§Edge Cases; counterexamples 1–3]
- [x] CHK020 Is every impossible stored state refused at load with a code, including unequal patch lists, amplitude
  or frequency 0 or 5, phase 12, no or four turnable patches, two beads on one sample, a bead on sample 24, a cradle of
  length 0 or 7, budget 0 and a solved start? [§Input schema; FR-R03G1401-003; US1 scenario 2; data-model]
- [x] CHK021 Is overflow excluded by stated bounds (each height at most 4 products of at most 4 · 16)? [§Edge Cases;
  plan §Fail-closed paths]
- [x] CHK022 Is every roll bounded (each step strictly lowers the height, at most 23 steps)? [Clarification 1;
  research S2]
- [x] CHK023 Is the constraint form defined: variable order (turnable patches), domain (48 values
  12 · (f − 1) + φ), judgement only of full settings, constraint numbering 0 teeter, 1 outside, 2 collision, and never
  refuting a solving setting? [FR-R03G1401-007; research S4; contract]

## Memory and performance
- [x] CHK024 Are size limits, work per judgement (24 sums of at most 4 terms, at most 4 rolls of at most 23 steps),
  the 110,592-setting bound and the digest's 4,096-setting limit stated consistently, with timing measured rather than
  asserted? [§Limits; §Input schema; plan Technical Context]

## Shared CyclicProfile.harmonicSum and CyclicProfile.descent lifts and reuse
- [x] CHK025 Are the summed table profile and the cyclic descent required to be game-free, documented, baselined and
  tested `VisualCoreMath` pieces named in the spec, and are `CyclicProfile.cosineTable`, `RingTurns`, `DialTurn`,
  `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces required to be
  reused without copies? [Spec §Shared code first, lifts named at checklist; FR-R03G1401-004, 010; §Proposed files;
  §Exit gates; research S1, S2]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G14, and no store listing, ads or data collection each stated? [Assumptions; plan Constitution table]
- [x] CHK027 Is duplication ruled out with named differences from Standing Wave Garden, Sinewave Sculptor, Polar
  Waveglass, Bessel Fountain, Harmonic Helix, Ripple Clockwork, Harmonic Archipelago and Amethyst Escape?
  [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK028 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G14-04, and device samples after ImplementationLock-100?
  [SC-R03G1401-001…008; plan run-check table; §UI behaviour]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- One item needed corrected text on 2026-12-22:
  - CHK025: the spec's shared-code list, §Exit gates and §Proposed files left the lifts conditional ("the plan's copy
    check decides", "if any", "any VisualCore lift"); they now name `CyclicProfile.harmonicSum`
    (`CyclicProfile+Harmonics.swift`) and `CyclicProfile.descent` with `CyclicDescent` (`CyclicProfile+Descent.swift`)
    with their tests, as the plan decided, and CI names group c.
- `/speckit-implement` reads these markers and does not change them.
