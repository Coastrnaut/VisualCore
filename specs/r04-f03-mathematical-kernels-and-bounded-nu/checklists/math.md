# Requirements Quality Checklist: Mathematical kernels and bounded numeric solvers (R04-F03)

**Purpose**: Test the written requirements of the Round 4 math audit and its four kernels for completeness, clarity,
consistency and measurability before tasks are generated.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md) · [plan.md](../plan.md)

`[x]` means the reviewer (the lead, under the owner's standing delegation) judged the requirement written well
enough; it does not mean anything is implemented. Gaps found were fixed in the spec or plan first and are named F1 ….

## Requirement Completeness

- [x] CHK001 Does the audit requirement fix the count and scope of needs (51 needs, 25 games, 8 families) and the
  verdict classes (reuse, adapter, missing, game-local, portrayal)? [Completeness, Spec §FR-R04F03-012,
  SC-R04F03-007]
- [x] CHK002 Are the rejection-as-duplicate conditions stated, so a kernel that repeats an existing declaration is
  refused? [Completeness, Spec §Rejection as a duplicate, FR-R04F03-010]
- [x] CHK003 Are all five K1 outcome classes (disjoint, vertex, edge, face, overlap) and the returned region defined?
  [Completeness, Spec §FR-R04F03-001/002]
- [x] CHK004 Is every new or modified source file listed, including the `ExactPolytope` access edit? [Completeness,
  Spec §Proposed files; F1 added the `ExactPolytope.swift` edit the plan's O1 named]
- [x] CHK005 Is the location of the independent model stated? [Completeness, Spec §Proposed files; F2 fixed
  "if the plan keeps it" to the spec's `model/` folder as the plan has it]
- [x] CHK006 Are the refusal cases of every kernel enumerated with their typed errors (at least 13: K2 4, K3 2,
  K4 7, K1 none with its reason)? [Completeness, Spec §FR-R04F03-004/006/008, SC-R04F03-005]
- [x] CHK007 Are documentation, API baseline and README requirements stated for every new public declaration?
  [Completeness, Spec §FR-R04F03-011/012; plan API estimate +32]

## Requirement Clarity

- [x] CHK008 Is K1's plane limit stated as a number with its justification (140 on the intersection path; 64 stays
  the cut limit)? [Clarity, Spec §FR-R04F03-002, Clarifications Q2]
- [x] CHK009 Is K2's rotation set defined exactly (24 signed permutation matrices of determinant +1, ordered as
  `LatticeSymmetry.symmetries(of:)` for a cube with improper elements removed)? [Clarity, Spec §FR-R04F03-003]
- [x] CHK010 Is the K2 kernel name tied to its served declarations so no type `PolytopePlacement` is expected?
  [Clarity, Spec §Summary; F3 states `ExactPolytope.placed(…)` and `LatticeSymmetry.properRotations`]
- [x] CHK011 Are K3's units (cell units only), its empty-mask outcomes and its module stated? [Clarity,
  Spec §FR-R04F03-005/011, Clarifications Q3/Q4]
- [x] CHK012 Is K4's angle bound for the refracted lattice direction stated numerically, with exact verdicts for
  total internal reflection and the critical angle? [Clarity, Spec §FR-R04F03-007, SC-R04F03-004]
- [x] CHK013 Is the replay hash defined by an exact byte layout (little-endian `Int64`, R03-F03's polytope layout)?
  [Clarity, Spec §FR-R04F03-009]

## Requirement Consistency

- [x] CHK014 Do the spec, plan and contracts agree on modules (K1, K2, K4 in VisualCoreMath; K3 in
  VisualCoreScenes) and on no `Int128` in public signatures? [Consistency, Spec §FR-R04F03-011, Clarifications Q5;
  plan §Project structure]
- [x] CHK015 Do the model's numbers in the spec agree with the model output (prediction digest `0f2b5cce…`, the K4
  hash ending `4e43562a`)? [Consistency, Spec §Success Criteria; plan O6 corrected a private-notes typo only]
- [x] CHK016 Is the volume need routed through the adapter consistently in audit, requirements and plan?
  [Consistency, Spec §FR-R04F03-010, Clarifications Q1]

## Acceptance Criteria Quality

- [x] CHK017 Are fixture counts and expected values stated for each kernel (K1 10 pairs both orders; K2 24 of 24;
  K3 5 pairs with squared maxima 61, 0, 400, undefined, 0; K4 1,296 of 1,296 verdicts)? [Measurability,
  Spec §SC-R04F03-001…004]
- [x] CHK018 Are the golden hashes required to equal the model on the host and the iOS 27.2 and 26.5 simulators?
  [Measurability, Spec §FR-R04F03-009, §Exit gates]
- [x] CHK019 Is the time limit measurable and is it stated whether tests assert it (suites < 2 s each, K3 on two
  2,048² masks < 1 s, measured and recorded, not asserted)? [Measurability, Spec §SC-R04F03-008]

## Scenario and Edge Case Coverage

- [x] CHK020 Are the degenerate inputs covered: a flat solid, grazing and normal incidence, both or one mask empty,
  a placement leaving the box? [Coverage, Spec §Edge Cases]
- [x] CHK021 Are the three real counterexamples stated with the result each kernel must give? [Coverage,
  Spec §Counterexamples]
- [x] CHK022 Is argument-order independence required where it matters (K1 class and region)? [Coverage,
  Spec §FR-R04F03-001]

## Non-Functional Requirements

- [x] CHK023 Are determinism and platform independence required (integer arithmetic, no time source, no GPU)?
  [Determinism, Spec §Nonfunctional guardrails, FR-R04F03-011]
- [x] CHK024 Are memory bounds stated for the largest input (K3 one `Int32` buffer, 16 MiB at 2,048²)? [Memory,
  Plan §Numeric bounds]
- [x] CHK025 Is the cost bound of each kernel stated (K3 O(width × height), no pairwise search)? [Performance,
  Spec §FR-R04F03-006]
- [x] CHK026 Are no-ads, privacy, licensing, paid-content and originality covered (pure math, no SDK, no network, no
  data collected, no third-party code, the one USD 1.99 unlock untouched)? [Spec §Assumptions, constitution]
- [x] CHK027 Are screenshots and GLSL stated as not applicable with a reason? [Spec §Exit gates "Screenshots: not
  applicable"; no shader is touched]

## Dependencies, Evidence and Regression

- [x] CHK028 Are the prior completions this feature builds on named (R03-F03 `ExactPolytope`, R03-F04
  `PolytopeMeshes`, R02-F12/F13)? [Dependency, Spec §Traceability]
- [x] CHK029 Is the evidence type of every gate stated (exact command exit as run-checks, the independent model
  replay, simulator results; signed device samples only after ImplementationLock-100)? [Evidence, Spec §Exit gates;
  plan §Run-checks]
- [x] CHK030 Is the seven-step reference regression in two chunks required because VisualCore changes, and are
  R03-F03's existing hashes required unchanged after the `ExactPolytope` edit? [Regression, Spec §SC-R04F03-006, F1]

## Notes

- Fixes applied before checking: F1 (the `ExactPolytope.swift` access edit added to §Proposed files), F2 (model kept
  in the spec's `model/` folder), F3 (K2's name served by `ExactPolytope.placed(…)` and
  `LatticeSymmetry.properRotations`).
- A ticked item is not evidence; the exit gates and run-checks are.

## Lead evaluation (2026-12-26)

All 30 items were read against spec.md (with Clarifications Q1–Q5 and F1–F3) and plan.md; 30 of 30 pass.
