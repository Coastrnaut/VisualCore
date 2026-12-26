# Specification Quality Checklist: R03-G25-02 — Geode Locksmith: deterministic solver, proof and replay

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — the feature is itself a library API inside the
  existing pure-logic module, so the requirements name the committed shared types they compose (the gate's purpose is
  reuse) and the proposed public names; no build tool, language feature or file layout beyond the required
  proposed-file list is prescribed in the requirements.
- [x] Focused on user value and business needs — the users are the curriculum compiler (R03-G25-03), the hints
  (R03-G25-07) and the regression suites; §Product meaning states the value.
- [x] Written for non-technical stakeholders — §Product meaning and the user stories read without the code; the rest
  is necessarily technical, as for every solver gate of round three.
- [x] All mandatory sections completed (user scenarios, requirements, success criteria).

## Requirement Completeness

- [ ] No [NEEDS CLARIFICATION] markers remain — no marker is written in the text; 14 decisions are recorded
  autonomously (Q1 … Q14), but 3 open points (default budget, witness edit order, CI placement) wait for the clarify
  session. Unchecked until clarify resolves them.
- [x] Requirements are testable and unambiguous — every FR names its oracle (plain enumeration, breadth-first walk,
  shared checker, play, validator, pinned digest, run-check).
- [x] Success criteria are measurable — counts (26 of 26 levels, 52 budget boundaries, 9 refusals, 7 tamperings, 11
  contrast commits, 9 validator levels, 3 counterexamples, 29 pins, 102 → 131 declarations, a mirror within 540 s)
  and pinned digests.
- [x] Success criteria are technology-agnostic (no implementation details) — they state outcomes and the evidence that
  proves them; the named run-checks are evidence references, not implementation choices.
- [x] All acceptance scenarios are defined — 5 stories, 14 scenarios, each with predicted values.
- [x] Edge cases are identified — trivial starts, ties, a ring three steps away, only the cut free, the offset at the
  rim, a flagged but solvable level, a solving state behind a lock, a witness above the level budget, the largest
  search; §Impossible states holds 11 rows, each with an asserting test.
- [x] Scope is clearly bounded — pure logic; no UI, renderer, curriculum, persistence or device work; no VisualCore,
  R03-G25-01 or `ci.yml` file edited (clarify point 3).
- [x] Dependencies and assumptions identified — §Assumptions with the traceability table to R03-G25-01 and the shared
  gates; source provenance.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — FR-R03G2502-001 … 014 map to SC-R03G2502-001 … 010
  and the exit-gate table.
- [x] User scenarios cover primary flows — witness, bounds, proof, rejection case, replay.
- [x] Feature meets measurable outcomes defined in Success Criteria — predicted by the independent model (prediction
  digest `b0d6decd3e61d1a9d802a8cf98908a24b905df0e15119df0fb929714c430ec6e`), which first reproduced all 29 pinned
  values of R03-G25-01; the predictions become evidence only through the tests.
- [x] No implementation details leak into specification — see the first item; the archived prompt's polytope
  clipping, epsilon predicates, tick-held predicate and mesh risks are recorded as differences from the committed
  kernel, not carried in as requirements.

## Notes

- Evaluated 2026-12-26 against the drafted spec. Items about technical depth pass with the stated qualification: a
  solver gate's stakeholders are engineers, and the round-three solver specs (R03-G24-02, R03-G23-02) set this depth.
- One item stays open until clarify resolves the three open points of the spec; every other item passes.
- Model values are predictions, not evidence; the replay digest is pinned only under the RECORD rule (two agreeing
  exit-0 host runs, then `pin-set`).
