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
- Re-validated after `/speckit-clarify` (session 2026-11-30, five answers in the spec's Clarifications); every item
  still passes, no marker changed. The draft's open choices are settled:
  1. **Level-frame state** (Q3): confirmed — the witness's actions less the final lock and `commit` (playing, earlier
     checkpoints as ghost markers, the last checkpoint passing in the preview), since with every lock made no preview
     and no designated star is drawn; the hero frame (won, crystal fraction 1) and the failed frame (level 1's
     immediate commit, failing `unfinished`, crystal fraction 0) complete the 17.
  2. **Alteration kinds** (Q2): sixteen, as in feature 538 — eleven level parts (star position, star kind, lens, near
     depth, zoom list, starting zoom, start angle, turnable gimbals, checkpoint, action budget, tutorial flag) and five
     plan or witness kinds (plan action, witness action by the final lock removed, per-action fingerprint, per-action
     state digest, counterexample states count), on levels 1, 41 and 81 with seed 2_549; every kind has an accepted
     candidate on every catalog level (checked against the 100 witness files), the checkpoint kind through its
     fallback (the last checkpoint repeated) on the 16 band-1 levels where a checkpoint uses every lens, level 1 among
     them, like feature 538's seam-removal fallback.
  3. **Pinning order** (Q5): confirmed — the golden file waits for R02-G25-05 … 07 to be recorded (07 is in progress);
     the solver regression, the memory check, the command and the CI step do not wait.
- Names confirmed (Q3–Q5): `STARLIGHT_SURVEYORS_WRITE_GOLDEN=1`, `golden-frames.json` (schema 1), the CI step
  "Starlight Surveyors regression (host)" after "Crystal Quarry regression (host)" running the
  `StarlightSurveyorsRegression` filter, `scripts/starlight_surveyors_regression.py` with `--dry-run` and
  `--skip-simulator`, `TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1`; the fallback rule (a frame or cycle with a
  `fallbackReason` fails with it); the test seed 2_549 (used nowhere in `Packages`).
- The description's fields (Q3), the tolerances (1/8-pixel quantum on the host, the feature-543 tolerances on the
  simulator), the memory cycle (Q4) and the command's options (Q5) are settled, following feature 538's answers.
