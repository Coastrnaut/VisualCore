# Specification Quality Checklist: R03-G20-02 — Time-Lock Labyrinth: deterministic solver, proof and replay

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-25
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

- As in R03-G17-02, R03-G18-02, R03-G19-02 and every round-three solver feature, the shared pieces and the proposed
  public names are named because the owner's reuse ruling (2026-12-03) makes reuse of the committed shared steps a
  requirement; every unbuilt name is marked a proposal and was grepped across `Packages/` with no match. The two lifts
  (`BlockJudgementMemo` and `BinaryBlockSearch`, clarify C1 … C3) follow rule 13: Pendulum Timeglass's whole-loop memo
  and binary-slot search glue would otherwise be copied by a second game.
- The values in §Model predictions come from an independent model built on the committed R03-G20-01 model
  (2026-12-25), which first reproduces all 20 pinned values of `TimeLockLabyrinthCoreTests` (including the search's
  work 6,151 and dead ends `0:19,1:3053`, which R03-G20-01's own replica had mispredicted); they are predictions,
  checked again by the tests. A model script (`check_spec.py`) confirmed every table value, seeded row, digest and
  fingerprint of the spec against the model, and the text rules (lines of at most 120 characters outside tables, LF,
  no e-mail shaped strings, home paths or UUIDs), on 2026-12-25.
- Mandatory sections: 5 user stories with acceptance scenarios, 13 functional requirements (FR-R03G2002-001 … 013),
  9 success criteria (SC-R03G2002-001 … 009), input schema, nonfunctional guardrails, impossible states (with the
  argument and the asserting test for each reason that cannot fire), replay strategy, invalid actions, UI behaviour,
  limits, 3 counterexamples with exact expected outputs on committed levels, code-only art acceptance (no renderer or
  UI change; screenshots belong to R03-G20-04 and R03-G20-05), source provenance, exit gates with run-check names,
  traceability, proposed files and duplicate-rejection conditions.
- The "Open points for clarify" section lists decisions recorded autonomously that clarify may revisit; none is a
  [NEEDS CLARIFICATION] marker.
- Validated in one pass on 2026-12-25; no item failed.
- Re-validated on 2026-12-25 after the clarify session (C1 … C5): every item still passes; no [NEEDS CLARIFICATION]
  marker exists and "Open points for clarify" lists none; the success criteria are stated as measurable outcomes with
  their oracles and runtimes kept as named evidence (C5), so the technology-agnostic item holds; `check_spec.py`
  confirmed the spec against the model (prediction digest `4a3e66fd…`) and the text rules.
