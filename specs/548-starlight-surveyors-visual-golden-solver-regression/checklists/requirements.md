# Specification Quality Checklist: R02-G25-08 — Starlight Surveyors: visual golden and solver regression

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-11-30
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details)
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification

## Notes

- The golden-set membership, the work bound, the memory bound, the switch name and the CI step are the regression's
  contract, kept as in feature 538 (as built at R02-G24-08); the bound is the solver's own `workBound` (486,031 states
  settled; largest catalog work 3,234, level 92). Names of the experience's files, switches and steps appear because
  they are the contract the gate's evidence checks, as in feature 538's spec.
- Every Starlight Surveyors fact in the spec's "Facts this draft rests on" was read in committed sources and content on
  2026-11-30 (solver, generator band profiles, witness files, scene geometry, snapshot, tiers, instrument scene,
  presenter, scenarios, CI workflow, seeds).
- Choices of this draft for `/speckit-clarify` to confirm or change:
  1. **Level-frame state.** The 15 level frames show the witness's actions less the final lock and commit (playing,
     earlier checkpoints as ghost markers, the last checkpoint passing in the preview), so the designated stars and held
     lenses are pinned; the alternative, every lock made but no commit, draws ghost markers only and pins no designated
     star. The won state is the hero frame (crystal fraction 1); the broken mark is the failed frame (level 1's
     immediate commit, failing `unfinished`).
  2. **Alteration kinds.** The list and count of kinds over the level parts (stars, lenses, near depth, zoom list,
     start, turnable gimbals, checkpoints, budget, tutorial) and the witness parts (action, fingerprint, state digest,
     counterexample states), on levels 1, 41 and 81 with seed 2_549, are settled in clarify.
  3. **Pinning order.** The golden baseline is pinned only after R02-G25-05 … 07 are recorded (07 is in progress); the
     solver regression, the memory check, the command and the CI step do not wait.
- The description's exact fields, the tolerances, the memory cycle and the command's options are settled in
  `/speckit-clarify`, following feature 538's answers where the games agree.
