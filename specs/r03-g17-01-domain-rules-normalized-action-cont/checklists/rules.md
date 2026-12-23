# Requirements Quality Checklist: R03-G17-01 — Photon Orchard rules

**Purpose**: Unit tests for the requirements of R03-G17-01, modelled on the rules.md files of R03-G15-01 and
R03-G16-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `LatticeAxis` and `GridPoint` lattice-step
lifts and their reuse, the trace bound, the prefix-sound constraint form, licensing, originality, paid content,
privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (size, emitter cells, directions and hues, prism
  cells, shifts and start directions, pinned, fruit cells and hues, leaf cells, budget, certifiedImpossible) and the
  derived bounds (sides 1 … 5, 2 … 64 cells, 1 … 4 emitters, 1 … 8 prisms with 1 … 4 turnable, 1 … 6 fruits, 0 … 16
  leaves, one object per cell)? [FR-R03G1701-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 11 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names and order? [FR-R03G1701-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakePrism, lockPrism, flashBudget, none), with the order
  in which the checks run? [Spec §Replay, invalid actions; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state (setting), moves (`DialTurn`, control the prism index,
  turnable prisms in order, +1 before −1), rulesID and outcome? [FR-R03G1701-010; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted turn and every restart), and does commit
  record nothing in the history? [FR-R03G1701-009; data-model transitions]

## Clarity
- [x] CHK006 Is a beam's route given exactly (start at the emitter's cell, one cell per step, prism: hue + δ mod 12
  then the prism's direction, end at the first fruit; lost out of the lattice, at a leaf, at an emitter or on a loop)?
  [Decisions 1, 2, 4; clarifications 2, 3, 5; FR-R03G1701-005]
- [x] CHK007 Is a fruit's state defined exactly (ripe: ≥ 1 arrival, all of its hue; dark: none; bruised: any other
  hue, even beside a beam of its hue)? [Decision 3; clarification 1; FR-R03G1701-005]
- [x] CHK008 Is "solved" defined exactly (every fruit ripe and no beam lost), depending only on the setting, with the
  5-tick hold explained as holding by construction? [Decisions 4, 6; clarification 4; FR-R03G1701-007]
- [x] CHK009 Is the reported failure fixed (impossible on a certified level, otherwise `unripe` with dark fruits,
  bruised fruits and lost beams, each ascending)? [Decision 5; data-model; contract §Texts]
- [x] CHK010 Is an unknown prism defined (any id other than a canonical `p<k>` of a prism 0 … n − 1), and is a
  direction other than ±1 refused with its own reason? [FR-R03G1701-008; §Replay; contract]
- [x] CHK011 Is the move one dial step through the fixed order +x, +y, +z, −x, −y, −z (wrapping −z ↔ +x), and is a
  turn that sends a beam nowhere useful defined (accepted, costs a move, judged at commit)? [Decision 7;
  FR-R03G1701-008; US2 scenario 1; §Edge Cases]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1701-008;
  §Replay, invalid actions; US2]
- [x] CHK013 Do a pinned prism, an unknown prism, a bad direction and an exhausted budget each have an acceptance
  scenario? [US2 scenarios 2 … 4]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  repeated commit defined? [FR-R03G1701-009; §Edge Cases]
- [x] CHK015 Are fruits, prisms and beams required to be readable without colour (hue glyph and number, a symbol per
  fruit state, an arrow and name per prism direction), with no UI in this feature? [§UI behaviour; plan pre-mortem;
  contract describe]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only, with a canonical encoding through `CanonicalJSON` and a `StableHash`
  fingerprint? [FR-R03G1701-002, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL, glass, light
  tubes and glow left to the renderer features? [§Replay strategy; FR-R03G1701-012; §UI behaviour; decision 6]
- [x] CHK018 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1701-011; §Replay; contract §Texts]

## Numeric robustness, edge cases and the trace bound
- [x] CHK019 Are these all addressed: the dial wrap, a prism sending a beam straight back, a re-entry with another hue
  that is not yet a loop, an emitter pointing out of the lattice, a fruit hit by its hue and another, two beams of its
  hue, a solved start, stale ticks, ended levels, a spent budget, restart at the start and overflow? [§Edge Cases;
  clarifications; counterexamples 1 … 3]
- [x] CHK020 Is every impossible stored state refused at load with a code, including a side 0 or 6, 1 or 65 cells,
  an object outside the lattice or two in one cell, 0 or 5 emitters, direction 6, hue 12, 0 or 9 prisms, shift 12,
  every prism pinned or five turnable, 0 or 7 fruits, 17 leaves, budget 0 and a solved start? [§Input schema;
  FR-R03G1701-003; US1 scenario 2; data-model]
- [x] CHK021 Is termination of every trace bounded by stated numbers (the loop key (prism, direction, hue), at most
  576 prism entries, at most 2,885 cells per beam and 11,540 per judgement) and overflow excluded (coordinates 0 … 4,
  every hue reduced mod 12, a nil step treated as out)? [§Edge Cases; §Limits; research S3; plan §Fail-closed paths]
- [x] CHK022 Is the prefix-sound constraint form defined: variable order (turnable prisms), domain (6 directions),
  when a beam is decided, judgement of decided beams only, numbering 0 lost, 1 wrong hue, 2 dark once all are
  decided, and never refuting a solving setting? [FR-R03G1701-007; research S4; contract §Constraint form]

## Memory and performance
- [x] CHK023 Are size limits, work per judgement, the 1,296-setting bound and the digest's 4,096-setting limit stated
  consistently, with timing measured rather than asserted? [§Limits; decision 8; plan Technical Context; data-model]

## Shared LatticeAxis and GridPoint lattice-step lifts and reuse
- [x] CHK024 Are the axis type, the lattice step and the box test required to be game-free, documented, baselined and
  tested `VisualCoreMath` pieces named in the spec, and are `HueStep`, `HueGlyph`, `GridPoint`, `RingTurns`,
  `DialTurn`, `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces
  required to be reused without copies? [Spec §Shared code first; FR-R03G1701-004, 010; §Proposed files; §Exit
  gates; research S1, S2]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK025 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G17, and no store listing, ads or data collection each stated? [Canonical overrides; Assumptions; plan
  Constitution table]
- [x] CHK026 Is duplication ruled out with named differences from every earlier chromatic game (Prism Symphony, Color
  Alchemy Spires, Gradient Locksmith, Neon Mosaic Route, Spectrum Garden, Color Vaults, Hue Compass, Colorfall
  Canyons) and the nearest wave games (Phase Prism, Interference Orchard), with beams turned in three dimensions that
  must end in a fruit of their hue as the unique mechanic? [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK027 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G17-04, and device samples after ImplementationLock-100?
  [SC-R03G1701-001 … 008; plan run-check table; §UI behaviour]
- [x] CHK028 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- Three items needed corrected text on 2026-12-23:
  - CHK024: the spec's shared-code list, FR-R03G1701-004, §Exit gates and §Proposed files left the lifts conditional
    ("decided at plan", "any lift the plan decides"); they now name `LatticeAxis` (`LatticeAxis.swift`) and
    `GridPoint.stepped(along:)` with `isInside(size:)` (`GridPoint+Lattice.swift`) with their tests, as the plan
    decided, and CI names group c.
  - CHK002: FR-R03G1701-003 listed `cells` fourth; the data model checks it after every list's length is known. The
    spec now gives the data model's order.
  - CHK026: Gradient Locksmith and Phase Prism were missing from §Rejection as a duplicate; both are now named.
- `/speckit-implement` reads these markers and does not change them.
