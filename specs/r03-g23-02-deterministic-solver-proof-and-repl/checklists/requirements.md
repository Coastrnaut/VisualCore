# Specification Quality Checklist: R03-G23-02 — Aurora Geode: deterministic solver, proof and replay

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — the feature is itself a library API inside the
  existing pure-logic module, so the requirements name the committed shared types they compose (the gate's purpose is
  reuse) and the proposed public names; no build tool, language feature or file layout beyond the required
  proposed-file list is prescribed in the requirements.
- [x] Focused on user value and business needs — the users are the curriculum compiler (R03-G23-03), the hints
  (R03-G23-07) and the regression suites; §Product meaning states the value.
- [x] Written for non-technical stakeholders — §Product meaning and the user stories read without the code; the
  rest is necessarily technical, as for every solver gate of round three.
- [x] All mandatory sections completed (user scenarios, requirements, success criteria).

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — 14 decisions recorded autonomously (Q1 … Q14); 3 open points are
  listed for clarify (§Open points for clarify), each with a proposed answer.
- [x] Requirements are testable and unambiguous — every FR names its oracle (enumeration, breadth-first distance,
  shared checker, play, validator, pinned digest, run-check).
- [x] Success criteria are measurable — counts (24 of 24 levels, 13 boundaries, 11 refusals, 6 tamperings, 8 contrast
  commits, 7 validator levels, 3 counterexamples, 27 pins, 110 → 140 declarations, mirrors within 540 s) and pinned
  digests.
- [x] Success criteria are technology-agnostic (no implementation details) — they state outcomes and the evidence
  that proves them; the named run-checks are evidence references, not implementation choices.
- [x] All acceptance scenarios are defined — 5 stories, 16 scenarios, each with predicted values.
- [x] Edge cases are identified — trivial starts, stranded levels, blocked paths, ties, pruning, locked sources, a
  flagged but solvable level, a witness above the budget, large levels, budget limits, tampered witnesses;
  §Impossible states holds 11 rows, each with an asserting test.
- [x] Scope is clearly bounded — pure logic; no UI, renderer, curriculum, persistence or device work; no VisualCore
  or R03-G23-01 file edited; one `ci.yml` hunk for the planned group move (group c at 455.12 s).
- [x] Dependencies and assumptions identified — §Assumptions with the traceability table to R03-G23-01 and the
  shared gates; §Source provenance.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — FR-R03G2302-001 … 014 map to SC-R03G2302-001 …
  010 and the exit-gate table.
- [x] User scenarios cover primary flows — witness, bounds, proof (including stranded), rejection case, replay.
- [x] Feature meets measurable outcomes defined in Success Criteria — predicted by the independent model (prediction
  digest `f5a7c8a392427d77adc138f840c524682da192a3830e19d9d9de6680b7a1a29d`), which first reproduced all 27 pinned
  values of R03-G23-01; the predictions become evidence only through the tests.
- [x] No implementation details leak into specification — see the first item; the archived prompt's polytope
  clipping, epsilon predicates, tick-held predicate and mesh risks are recorded as differences from the committed
  kernel, not carried in as requirements.

## Notes

- Evaluated 2026-12-26 against the drafted spec. Items about technical depth pass with the stated qualification: a
  solver gate's stakeholders are engineers, and the round-three solver specs (R03-G22-02 and earlier) set this depth.
- Model values are predictions, not evidence; the replay digest is pinned only under the RECORD rule (two agreeing
  exit-0 host runs, then `pin-set`).
- Clarify (2026-12-26) resolved the three open points: the moved games go to group a; the breadth-first state is the
  public setting; the worst level runs once at the default budget with a fixed fallback. Every item still passes.
