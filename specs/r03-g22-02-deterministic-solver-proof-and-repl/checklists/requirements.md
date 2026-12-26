# Specification Quality Checklist: R03-G22-02 — Moire Observatory: deterministic solver, proof and replay

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — the feature is itself a library API inside the
  existing pure-logic module, so the requirements name the committed shared types they compose (the gate's purpose is
  reuse) and the proposed public names; no build tool, language feature or file layout beyond the required
  proposed-file list is prescribed in the requirements.
- [x] Focused on user value and business needs — the users are the curriculum compiler (R03-G22-03), the hints
  (R03-G22-07) and the regression suites; §Product meaning states the value.
- [x] Written for non-technical stakeholders — §Product meaning and the user stories read without the code; the
  rest is necessarily technical, as for every solver gate of round three.
- [x] All mandatory sections completed (user scenarios, requirements, success criteria).

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — 14 decisions recorded autonomously; the 5 open points were answered in the clarify session of 2026-12-26 (re-validated: 16/16, no change).
- [x] Requirements are testable and unambiguous — every FR names its oracle (enumeration, breadth-first count,
  shared checker, play, validator, pinned digest).
- [x] Success criteria are measurable — counts (24 of 24, 11 boundaries, 9 refusals, 6 tamperings, 12 contrast
  commits, 5 validator levels, 117 → 146 declarations) and pinned digests.
- [x] Success criteria are technology-agnostic (no implementation details) — they state outcomes and the evidence
  that proves them; the named run-checks are evidence references, not implementation choices.
- [x] All acceptance scenarios are defined — 5 stories, 16 scenarios, each with predicted values.
- [x] Edge cases are identified — trivial starts, ties, pruning, ring distance, locked layers, dead root, flagged but
  solvable, witness above the budget, large level, budget limits; §Impossible states holds 11 rows.
- [x] Scope is clearly bounded — pure logic; no UI, renderer, curriculum, persistence or device work; no VisualCore
  or R03-G22-01 file edited; `ci.yml` only past 459 s.
- [x] Dependencies and assumptions identified — §Assumptions with the traceability table to R03-G22-01 and the
  shared gates; §Source provenance.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — FR-R03G2202-001 … 013 map to SC-R03G2202-001 …
  009 and the exit-gate table.
- [x] User scenarios cover primary flows — witness, bounds, proof, rejection case, replay.
- [x] Feature meets measurable outcomes defined in Success Criteria — predicted by the independent model (prediction
  digest `f980bb4e28a0dd794d6975cf0a364118fa0b5e57c2179eade43b9b6122316193`), which first reproduced all 24 pinned
  values of R03-G22-01; the predictions become evidence only through the tests.
- [x] No implementation details leak into specification — see the first item; the archived prompt's sinusoid, path
  sampling, tick-held predicate and swept-segment collision are recorded as contradictions with the committed
  kernel, not carried in as requirements.

## Notes

- Evaluated 2026-12-26 against the drafted spec. Items about technical depth pass with the stated qualification: a
  solver gate's stakeholders are engineers, and the round-three solver specs (R03-G21-02 and earlier) set this
  depth.
- Model values are predictions, not evidence; the replay digest is pinned only under the RECORD rule (two agreeing
  exit-0 host runs, then `pin-set`).
- Open for clarify: default budget, reuse of the solve glue, the extreme level in the tests, the number of seeded
  levels, and the archived predicate's leftovers.
