# Requirements Quality Checklist: R03-G18-01 — Wavefront Weaver rules

**Purpose**: Unit tests for the requirements of R03-G18-01, modelled on the rules.md files of R03-G16-01 and
R03-G17-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `CyclicProfile.travelIndex` lift and
reuse, the readout bound, the exact-coherence node rule, the prefix-sound constraint form over cells and phases,
licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (size, wavelength, source cells and phases, anchored,
  locked, rock, target and forbidden cells, budget, certifiedImpossible) and the derived bounds (sides 1 … 4, 2 … 64
  cells, 1 … 4 sources, 0 … 16 rocks, 1 … 8 targets, 0 … 8 forbidden cells, some source free)?
  [FR-R03G1801-001; Spec §Input schema; data-model]
- [x] CHK002 Is every load refusal tied to one reason code, in one order shared by spec and data model (version, id,
  size, wavelength, sources, anchored, locked, rocks, targets, forbidden, cells, budget, startSolved)?
  [FR-R03G1801-003; data-model]
- [x] CHK003 Are the readout's contents fully listed (per cell distances, arrivals, intensity, node flag; per target
  and forbidden cell its state)? [FR-R03G1801-006; data-model §WavefrontReadout]
- [x] CHK004 Are all six action kinds, their tick rule and every rejection reason with its cue specified?
  [FR-R03G1801-008; Spec §Replay, invalid actions; contract]
- [x] CHK005 Are undo, redo, restart and commit outcomes (open, failedCommit, solved, impossible) specified, including
  that a commit on a certified level reports impossible? [FR-R03G1801-009; US4; decision 6]
- [x] CHK006 Are the fixture's start, unique solution, witness length, number of shortest sequences, reachable-state
  count and budget-bounded count all stated? [Spec §Certified fixture]
- [x] CHK007 Are the proposed files complete, including the shared `CyclicProfile+Travel.swift` with its tests and
  baseline line, Package.swift, ci.yml and the documents? [Spec §Proposed files; plan §Project Structure]

## Clarity
- [x] CHK008 Is "bright node" defined exactly (every arrival index 0, equivalently intensity 8 · sources), with equal
  arrivals at another index and a high intensity explicitly excluded? [Decision 3; Clarification 1]
- [x] CHK009 Is the arrival index formula ((12 / λ) · d + φ) mod 12 stated with d the taxicab distance and λ from a
  fixed set {2, 3, 4, 6, 12}? [Decisions 1–3; Clarification 5]
- [x] CHK010 Is "woven" defined as every target a node and no forbidden cell a node, with `missing` and `burning`
  listing indices in ascending order? [Decision 4; data-model §WeaveJudgement]
- [x] CHK011 Is the meaning of blocked moves exact (rock, other source, lattice edge block; targets and forbidden
  cells do not)? [Decision 5; Clarification 3; Edge Cases]
- [x] CHK012 Are the pinned cosine table's twelve values written out, so the intensity of any state is computable from
  the spec alone? [Spec §Canonical overrides, shared code]

## Input, actions, UX clarity and accessibility
- [x] CHK013 Are source ids canonical (`s<k>`, k in 0 … n − 1, no sign or leading zero) and is a non-canonical id an
  unknown source? [Spec §Replay, invalid actions; contract]
- [x] CHK014 Is the rejection check order total, so one invalid action maps to one reason? [Spec §Replay, invalid
  actions]
- [x] CHK015 Is colour never required: are sources, targets, forbidden cells, nodes and phases readable by number,
  symbol or glyph, and are the describe texts specified? [Spec §UI behaviour; contract §Texts; Assumptions]
- [x] CHK016 Is the UI explicitly out of scope here, with the GL-screenshot (not mockup) and code-only art acceptance
  assigned to R03-G18-04 on? [Spec §UI behaviour]

## Determinism and GLSL 3 portability
- [x] CHK017 Is state a pure function of the level and the accepted actions, with no random source, wall clock, float
  or shader deciding anything, and the tick excluded from the play fingerprint? [FR-R03G1801-011, 012; §Replay]
- [x] CHK018 Is the GLSL boundary named only as a later interface (no shader in this feature), with shaders portraying
  CPU truth? [Plan §Architecture; FR-R03G1801-012]

## Numeric robustness, edge cases and the readout bound
- [x] CHK019 Are overflow and malformed states specified (travel index nil → arrival 6, never a node; missing entries
  from the start; phases wrapped)? [Contract §Malformed states; plan §Fail-closed]
- [x] CHK020 Are the edge cases complete: a node under a source, a 2-cell lattice, wrapping dials, anchored and locked
  sources, neighbouring cells never both nodes, a start that already weaves? [Spec §Edge Cases; Clarification 2]
- [x] CHK021 Is the readout bounded (64 cells × 4 sources = 256 distances; at most 32 moves per state) and the digest
  limited to 4,096 states with nil above? [Spec §Limits; contract]
- [x] CHK022 Is the constraint form prefix-sound by its definition (variables per source: cell if movable, then phase if
  tunable; constraints 0, 1, 2 judged on decided sources only), and is it stated that it covers legal placements,
  not reachability? [Decision 7; contract §Constraint form; research S4]

## Memory and performance
- [x] CHK023 Are memory and work bounds stated with numbers (readout under 10 KB, digest under 1 MB, fixture search
  253 units of work) and measured on the host rather than asserted from plan text? [Plan §Memory budget; research S4]

## Shared CyclicProfile.travelIndex lift and reuse
- [x] CHK024 Is the lift justified by a named second user (Interference Orchard's private `tableIndex`), placed in its
  own file with tests and a baseline line, and named consistently in spec, plan, research and contract?
  [FR-R03G1801-004; research S1; Spec §Proposed files; §Exit gates]
- [x] CHK025 Is it stated that every other shared piece is reused, not re-implemented, and that Interference Orchard is
  left unchanged? [Spec §Shared code first; contract]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Does §Rejection as a duplicate name every related game (Interference Orchard, the four curve games,
  Standing Wave Garden, Bessel Fountain, Polar Waveglass, Surface Sonata, Photon Orchard, round two) with the
  difference that keeps this game distinct? [Spec §Rejection as a duplicate]
- [x] CHK027 Are premium entitlement (shared purchase controller), no advertising, no tracking, no login and offline
  play stated, with no store or price item in this feature? [Spec §Canonical overrides; constitution XI, XII]

## Testing and evidence
- [x] CHK028 Is every success criterion measurable by a named command and run-check, with simulator runs held (not
  failed) until the owner's Developer Tools step and device work only after ImplementationLock-100?
  [SC-R03G1801-001 … 008; plan run-check table]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- Four items needed corrected text on 2026-12-23:
  - CHK024: FR-R03G1801-004 did not name `CyclicProfile.travelIndex`; it now does, as the plan decided (the spec's
    shared-code list, §Exit gates and §Proposed files were corrected with the plan commit).
  - CHK020: the edge case limited "neighbouring cells never both nodes" to even wavelengths; it holds at every allowed
    wavelength (arrivals differ by 12 / λ ≠ 0 mod 12) and now says so; counterexample 1's title follows.
  - CHK002: US1 scenario 2 described the lattice-size refusal confusingly ("64 + 16 = 80"); it now names [4, 4, 5]
    (refused by its side) and [1, 1, 1].
  - CHK026: Bessel Fountain was described with Standing Wave Garden's mechanic; both are now described from their
    README rows.
- `/speckit-implement` reads these markers and does not change them.
