# Requirements Quality Checklist: R03-G16-01 — Color Vaults rules

**Purpose**: Unit tests for the requirements of R03-G16-01, modelled on the rules.md files of R03-G14-01 and
R03-G15-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `HueStep.isOnArc` and
`DriveTree.adjacentPairs` lifts and their reuse, the prefix-sound constraint form, licensing, originality, paid
content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (parents, source, shifts, filter starts and widths,
  pinned, targets, budget, certifiedImpossible) and the derived bounds (2 … 12 chambers, depth ≤ 3, ≤ 3 children,
  1 … 4 turnable gates, at least one target, none on the outer vault)? [FR-R03G1601-001; Spec §Input schema;
  data-model]
- [x] CHK002 Are all 11 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names and order? [FR-R03G1601-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeGate, lockGate, flashBudget, none), with the order in
  which the checks run? [Spec §Replay, invalid actions; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state (setting), moves (`DialTurn`, control the gate's chamber
  index, turnable gates in chamber order, +1 before −1), rulesID and outcome? [FR-R03G1601-010; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted turn and every restart), and does commit
  record nothing in the history? [FR-R03G1601-009; data-model transitions]

## Clarity
- [x] CHK006 Is a chamber's hue given exactly ((h_parent + δ) mod 12 along its path from the source) and its light
  exactly (parent lit and own hue off the arc (h − a) mod 12 < w, tested after the gate's shift)? [Decisions 1 … 3;
  clarification 4; FR-R03G1601-005]
- [x] CHK007 Are the walls defined exactly (parent–child and siblings, the outer vault included) and the exclusion
  limited to two lit chambers of equal hue? [Decision 4; clarifications 1 … 3; §Edge Cases]
- [x] CHK008 Is "solved" defined exactly (every hue target lit with its hue, every dark target dark, no clash),
  depending only on the setting, with the 5-tick hold explained as holding by construction? [Decision 6;
  FR-R03G1601-007]
- [x] CHK009 Is the reported failure fixed (impossible on a certified level, otherwise `unmatched` with astray, leaking
  and clashing chambers, each sorted, clashes as lower–higher pairs)? [Decision 5; data-model; contract §Texts]
- [x] CHK010 Is an unknown gate defined (any id other than a canonical `g<k>` of a chamber 1 … n − 1, the outer vault
  included), and is a direction other than ±1 refused with its own reason? [FR-R03G1601-008; §Replay; contract]
- [x] CHK011 Is the move one gate step (wrapping 11 ↔ 0), and is a turn of a dark chamber's gate defined (accepted,
  costs a move, recolours the hidden subtree)? [Clarification 5; §Edge Cases]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1601-008;
  §Replay, invalid actions; US2]
- [x] CHK013 Do a pinned gate, an unknown gate, a bad direction and an exhausted budget each have an acceptance
  scenario? [US2 scenarios 2 … 4]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  repeated commit defined? [FR-R03G1601-009; §Edge Cases]
- [x] CHK015 Are chambers and gates required to be readable without colour (hue glyph and number, a symbol for lit or
  dark and for each target state), with no UI in this feature? [§UI behaviour; plan pre-mortem; contract describe]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only, with a canonical encoding through `CanonicalJSON` and a `StableHash`
  fingerprint? [FR-R03G1601-002, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL, glass and tube
  animation left to the renderer features? [§Replay strategy; FR-R03G1601-012; §UI behaviour; decision 6]
- [x] CHK018 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1601-011; §Replay; contract §Texts]

## Numeric robustness and edge cases
- [x] CHK019 Are these all addressed: the shift wrap, width 0 and width 6 filters, a hue target on a dark chamber, a
  shift 0 echoing the parent, dark chambers never clashing, a solved start, stale ticks, ended levels, a spent
  budget, restart at the start and overflow? [§Edge Cases; counterexamples 1 … 3]
- [x] CHK020 Is every impossible stored state refused at load with a code, including 1 or 13 chambers, a later or
  missing parent, depth 4, four children, source 12, shift 12, width 7, all gates pinned or five turnable, target 13,
  a target on the outer vault, no target, budget 0 and a solved start? [§Input schema; FR-R03G1601-003; US1
  scenario 2; data-model]
- [x] CHK021 Is overflow excluded by stated bounds (every hue reduced mod 12 at each gate, at most 12 chambers and 21
  walls)? [§Edge Cases; §Limits; plan §Fail-closed paths]
- [x] CHK022 Is the prefix-sound constraint form defined: variable order (turnable gates), domain (12 shifts), when a
  chamber is decided, judgement of decided chambers only, numbering 0 astray, 1 leak, 2 clash, and never refuting a
  solving setting? [FR-R03G1601-007; research S4; contract §Constraint form]

## Memory and performance
- [x] CHK023 Are size limits, work per judgement (12 chambers, 21 walls), the 20,736-setting bound and the digest's
  4,096-setting limit stated consistently, with timing measured rather than asserted? [§Limits; decision 8; plan
  Technical Context; data-model]

## Shared HueStep.isOnArc and DriveTree.adjacentPairs lifts and reuse
- [x] CHK024 Are the arc test and the wall pairs required to be game-free, documented, baselined and tested
  `VisualCoreMath` pieces named in the spec, and are `HueStep`, `HueGlyph`, `DriveTree.turned`, `RingTurns`,
  `DialTurn`, `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces
  required to be reused without copies? [Spec §Shared code first; FR-R03G1601-004, 010; §Proposed files; §Exit
  gates; research S1 … S3]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK025 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G16, and no store listing, ads or data collection each stated? [Canonical overrides; Assumptions; plan
  Constitution table]
- [x] CHK026 Is duplication ruled out with named differences from Gradient Locksmith, Color Alchemy Spires, Spectrum
  Garden, Prism Symphony, Neon Mosaic Route, Interference Orchard, Hue Compass and Colorfall Canyons, with the nested
  subtree shift and subtree darkening as the unique mechanic? [§Rejection as a duplicate]

## Testing and evidence
- [x] CHK027 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G16-04, and device samples after ImplementationLock-100?
  [SC-R03G1601-001 … 008; plan run-check table; §UI behaviour]
- [x] CHK028 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- Two items needed corrected text on 2026-12-23:
  - CHK024: the spec's shared-code list, §Exit gates and §Proposed files left the lifts conditional ("decided by the
    plan's copy check", "the lifts the plan decides", "any lift"); they now name `HueStep.isOnArc`
    (`HueStep+Arc.swift`) and `DriveTree.adjacentPairs` (`DriveTree+Adjacency.swift`) with their tests, as the plan
    decided, and CI names group c.
  - CHK021, CHK023: §Limits stated 66 wall pairs, a bound for any 12 nodes; the tree limits give at most 21 (11
    parent–child, 10 sibling), now stated in the spec and the data model (corrected during plan).
- `/speckit-implement` reads these markers and does not change them.
