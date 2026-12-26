# Specification Quality Checklist: R03-G24-02 — Snowflake Foundry: deterministic solver, proof and replay

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — the feature is itself a library API inside the
  existing pure-logic module, so the requirements name the committed shared types they compose (the gate's purpose is
  reuse) and the proposed public names; no build tool, language feature or file layout beyond the required
  proposed-file list is prescribed in the requirements.
- [x] Focused on user value and business needs — the users are the curriculum compiler (R03-G24-03), the hints
  (R03-G24-07) and the regression suites; §Product meaning states the value.
- [x] Written for non-technical stakeholders — §Product meaning and the user stories read without the code; the rest
  is necessarily technical, as for every solver gate of round three.
- [x] All mandatory sections completed (user scenarios, requirements, success criteria).

## Requirement Completeness

- [ ] No [NEEDS CLARIFICATION] markers remain — 12 decisions recorded autonomously (Q1 … Q12); 3 open points are
  marked for clarify (§Open points for clarify: default budget, the role of the archived breadth-first search, CI
  placement), each with a proposed answer. Expected to pass after clarify.
- [x] Requirements are testable and unambiguous — every FR names its oracle (plain enumeration, breadth-first walk,
  shared checker, play, validator, pinned digest, run-check).
- [x] Success criteria are measurable — counts (26 of 26 levels, 51 budget boundaries, 9 refusals, 7 tamperings, 12
  contrast commits, 8 validator levels, 3 counterexamples, 28 pins, 107 → 136 declarations, a mirror within 540 s)
  and pinned digests.
- [x] Success criteria are technology-agnostic (no implementation details) — they state outcomes and the evidence that
  proves them; the named run-checks are evidence references, not implementation choices.
- [x] All acceptance scenarios are defined — 5 stories, 14 scenarios, each with predicted values.
- [x] Edge cases are identified — trivial starts, ties, a refuted root, nearly all dials locked, a flagged but solvable
  level, a solving rule behind a lock, a witness above the level budget, the largest mould; §Impossible states holds 10
  rows, each with an asserting test.
- [x] Scope is clearly bounded — pure logic; no UI, renderer, curriculum, persistence or device work; no VisualCore,
  R03-G24-01 or `ci.yml` file edited (clarify point 3).
- [x] Dependencies and assumptions identified — §Assumptions with the traceability table to R03-G24-01 and the shared
  gates; source provenance.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — FR-R03G2402-001 … 014 map to SC-R03G2402-001 … 010
  and the exit-gate table.
- [x] User scenarios cover primary flows — witness, bounds, proof, rejection case, replay.
- [x] Feature meets measurable outcomes defined in Success Criteria — predicted by the independent model (prediction
  digest `a24fe8e13a8a984eae22b98d2f3d397533c260fbf5faf7a4ef02e2bf8af85964`), which first reproduced all 28 pinned
  values of R03-G24-01; the predictions become evidence only through the tests.
- [x] No implementation details leak into specification — see the first item; the archived prompt's polytope
  clipping, epsilon predicates, tick-held predicate and mesh risks are recorded as differences from the committed
  kernel, not carried in as requirements.

## Notes

- Evaluated 2026-12-26 against the drafted spec. Items about technical depth pass with the stated qualification: a
  solver gate's stakeholders are engineers, and the round-three solver specs (R03-G23-02, R03-G22-02) set this depth.
- One item is open by design: the three [NEEDS CLARIFICATION] points go to `/speckit-clarify`.
- Model values are predictions, not evidence; the replay digest is pinned only under the RECORD rule (two agreeing
  exit-0 host runs, then `pin-set`).
