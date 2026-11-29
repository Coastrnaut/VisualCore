# Requirements Quality Checklist: R02-G25-02 level generator and solver witness

**Purpose**: Unit tests for the requirements of feature 542 (player impact, generator, band profiles, solver,
minimality proof, difficulty, witness, digest, progression, error states, provenance, scope, test split)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 532's checklist; every item
but CHK006, CHK027 and CHK029 passed at first reading; their failures were corrected in the artifacts the same day.

## Player impact

- [x] CHK001 Is the player's promise (every level winnable within its budget, and proof that fewer turns and zooms
  cannot win) stated as independently testable stories? [Clarity, Spec §User Story 1; SC-R02G2502-001, 005]
- [x] CHK002 Is difficulty climbing by band made concrete and monotone (gimbals, zoom settings, checkpoints, pairs, plan
  length, lens radius, near depth), never by faster reactions? [Measurability, Spec §Clarifications Q2; User Story 3]
- [x] CHK003 Is it defined how the first levels teach (tutorial flag on levels 1 … 3, band 1 with one checkpoint of one
  pair and slack of at least 5, the emphasis fixing the first action)? [Coverage, Spec §Clarifications Q1–Q2]

## Kernel use

- [x] CHK004 Is it stated that no kernel extension is needed and why the move space is bounded (budgets inside 1 … 24,
  zoom list, turnable gimbals, checkpoints, fixed move order)? [Completeness, Spec §Canonical overrides; Research R1]
- [x] CHK005 Is it stated that the whole pose space (1,270,080 poses) is never enumerated and that the work bound of
  486,031 follows by arithmetic below the node limit? [Clarity, Spec §Canonical overrides; Assumptions]

## Generator

- [x] CHK006 Is the candidate draw order fixed and every drawn value's range given by band, including each plan
  action's kind and direction where a move is illegal? [Clarity, Spec §Clarifications Q1–Q2; Research R2] (fixed
  2026-11-29)
- [x] CHK007 Are the skip reasons and the candidate bound with its refusal defined? [Completeness, Spec §Clarifications
  Q1; Edge Cases; Research R2]
- [x] CHK008 Are the lenses and designated stars placed from the winning plan (research R18), and the bright decoys
  kept only when they glare at no locked pose, so the plan wins? [Clarity, Spec §Clarifications Q1]
- [x] CHK009 Is "genuinely different from adjacent seeds" made measurable (fingerprint and sky)? [Measurability, Spec
  §FR-R02G2502-007; Research R2]
- [x] CHK010 Are the control emphases quantized to legal values and the required concepts and keep-out phrases mapped
  to rules? [Coverage, Spec §Assumptions; FR-R02G2502-009]

## Solver and proof

- [x] CHK011 Are the search order, free locks, reachability rule, depth bound and counted work bound defined?
  [Clarity, Spec §Clarifications Q3; Research R3]
- [x] CHK012 Is the minimality proof defined as the per-depth counts with none winning, and its independent check
  (validator in bands 1–2, enumeration of p − 1 in bands 3–5) argued sound? [Measurability, Spec §SC-R02G2502-002;
  Clarifications Q4; Research R6]
- [x] CHK013 Is the nearest miss ranked exactly and deterministically (lock count, failures, exact error sum in 128
  and 256 bits, earliest settled)? [Clarity, Spec §Clarifications Q3; Research R5]
- [x] CHK014 Is it stated that every plan is replayed through the play? [Completeness, Spec §FR-R02G2502-002;
  Contracts §api.md]
- [x] CHK015 Are boundary cases decided by the kernel's integers with no tolerance and no platform floating point?
  [Consistency, Spec §Edge Cases; Excluded scope; Plan §Technical Context]

## Difficulty, witness and catalog

- [x] CHK016 Are the difficulty fields and the progression rule stated and consistent across spec, data model and
  contract? [Consistency, Spec §FR-R02G2502-003; Clarifications Q4; Data model]
- [x] CHK017 Is the witness layout fixed to the byte (schema 1, sorted keys, pretty-printed, one final newline, the
  state-digest text) and its regeneration switch named? [Clarity, Spec §Clarifications Q5; Research R7]
- [x] CHK018 Is the truth metric (reprojection residual and aperture intersection error) mapped to witness fields?
  [Traceability, Spec §FR-R02G2502-004; Traceability]
- [x] CHK019 Is the catalog digest's input and pinning stated? [Clarity, Spec §Clarifications Q5; Research R8]

## Empty and error states

- [x] CHK020 Is generation failure defined (no candidate within 1,024 is `r02-g25.generation` with the entry number,
  and the catalog call throws rather than returning part)? [Edge Case, Spec §Edge Cases; Contracts §api.md]
- [x] CHK021 Are newer schemas, damaged files and levels the kernel refuses mapped to named reasons
  (`r02-g25.newer-schema`, `r02-g25.malformed`)? [Edge Case, Spec §Clarifications Q5; Research R7]
- [x] CHK022 Is a witness that no longer replays or differs from its recomputation refused (`r02-g25.witness`, the
  first differing part named)? [Edge Case, Spec §Clarifications Q5; Research R7]
- [x] CHK023 Is it defined who may write the witness files and how a stray write from an isolated copy is caught?
  [Completeness, Plan §Parallel work; Quickstart]

## Provenance and feasibility

- [x] CHK024 Is the source licence and originality stated (manifest copied from the project's archived design with
  its provenance, every star, lens and pose generated by code, no copied levels)? [Completeness, Spec §Assumptions;
  Contracts §api.md; Plan §Constitution Check X]
- [x] CHK025 Is code-only feasibility shown by arithmetic (states per band, per-candidate cost, group of five) on
  Foundation, Synchronization and VisualCoreMath alone? [Measurability, Plan §Technical Context; Research R4]

## Scope, devices and tests

- [x] CHK026 Is iPad and iPhone layout stated as out of scope (the feature draws nothing)? [Completeness, Spec
  §Assumptions; Excluded scope]
- [x] CHK027 Is it stated that the feature's proof is host-only and that the simulator runs in its evidence are
  standing regressions? [Clarity, Spec §Excluded scope; Quickstart] (fixed 2026-11-29)
- [x] CHK028 Is it stated that the feature has no future D1, D2 or D3 evidence (no device-only items)? [Completeness,
  Spec §Canonical overrides; Excluded scope]
- [x] CHK029 Is the per-test time bound stated without a CI wall-clock assertion, including how the shared catalog
  build counts? [Measurability, Spec §SC-R02G2502-006; Clarifications Q5; Plan §Technical Context] (fixed 2026-11-29)
- [x] CHK030 Are INV-06 and INV-12 given named tests with their neighbouring-input seeds? [Traceability, Spec
  §FR-R02G2502-008; Research R8]
- [x] CHK031 Are excluded items listed? [Completeness, Spec §Excluded scope]

## Notes

- `/speckit-implement` reads these markers and does not change them.
- Failed at first reading and fixed the same day: CHK006 (a plan action's direction was not defined where the drawn
  direction is illegal, such as the zoom at the end of its list), CHK027 (host-only proof not stated while the
  evidence lists simulator runs), CHK029 (SC-R02G2502-006 said each test under 10 s while the plan's shared catalog
  build is estimated at 15–20 s).
