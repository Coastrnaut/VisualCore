# Specification Quality Checklist: R03-G21-05 — Phase Garden: GLSL lighting and post-processing visual signature

**Purpose**: Validate specification completeness and quality before proceeding to planning

**Created**: 2026-12-26

**Feature**: [spec.md](../spec.md)

A ticked item was checked by the drafting agent on the text of spec.md; the lead repeats the check before installing it.

## Content Quality

- [x] No implementation details beyond what the archived prompt demands — only named reuse constraints remain: GLSL, the
      shared renderer, shared type names and file names appear because the prompt asks for a shader pipeline, the real
      renderer and "every new file"; unbuilt files, types and constants are marked as proposals.
- [x] Focused on user value and product needs — §Product meaning and five player-facing stories come first.
- [x] Readable for non-specialists where it speaks of the product — stories, state cues and counterexamples use plain
      words; formulas are confined to the clarifications, the class table and the guardrails.
- [x] All mandatory sections completed — scenarios, requirements, success criteria, assumptions.

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — five open points (O1 … O5) stand in §Open points for the clarify step,
      each with options and a recommendation that the text already follows.
- [x] Requirements are testable and unambiguous — FR-R03G2105-001 … 012; every state has a formula or a rule citation.
- [x] Success criteria are measurable — SC-R03G2105-001 … 008 each name counts, bounds or byte equality.
- [x] Success criteria are technology-agnostic where the product allows — the GL stills, parity and digest criteria name
      the renderer because the archived prompt requires real GL evidence.
- [x] All acceptance scenarios are defined — 5 stories with 3, 4, 3, 3 and 3 scenarios (16).
- [x] Edge cases are identified — among them sync ticks without raised petals, cascades, partial and lost common blooms,
      loop wraps, uncodable parts and shader failure.
- [x] Scope is clearly bounded — no presenter, registration, camera, gesture, scrub, spoken description or iOS 26.5 run;
      each is assigned to its gate.
- [x] Dependencies and assumptions identified — the record of R03-G21-04, the shared pieces of R03-G17-05, R03-G19-05
      and R03-G20-05, and the hand-over to R03-G21-06.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — see the map below.
- [x] User scenarios cover the primary flows — still picture, ghost trails and petal ages, state reading, motion and
      safety, quality and evidence.
- [x] The feature meets the measurable outcomes defined in Success Criteria — as a specification: each outcome has a
      named test or run-check; nothing is built or measured yet.
- [x] No unmarked claim of finished work — files, constants and types of this gate are proposals; figures carry (S), (C)
      or (E), or stand in a section that names its mark.

| Requirement | Checked by |
|---|---|
| FR-R03G2105-001 | SC-001, SC-007 |
| FR-R03G2105-002 | SC-001, SC-005, SC-008 |
| FR-R03G2105-003 | SC-001, SC-002, SC-003, SC-005 |
| FR-R03G2105-004 | SC-001, SC-002, SC-003, SC-005 |
| FR-R03G2105-005 | SC-001, SC-002, SC-003 |
| FR-R03G2105-006 | SC-003, SC-005, SC-007 |
| FR-R03G2105-007 | SC-001, SC-004 |
| FR-R03G2105-008 | SC-003, SC-004 |
| FR-R03G2105-009 | SC-001 |
| FR-R03G2105-010 | SC-005, SC-006, SC-007 |
| FR-R03G2105-011 | SC-007, SC-008 |
| FR-R03G2105-012 | SC-008 |

## Notes

- The (C) figures come from two drafting scripts that import the independent models of R03-G21-04 and R03-G19-05. This
  gate's own model has not run; it re-derives each figure before a test relies on it.
- Not predicted: pixel areas, the glow band's gain, flashes on pixels, uniform vector counts and the look digest. If the
  glow band misses 0.02, the glow setting or the levels change before the digest is pinned.
- Implement cannot start before R03-G21-04 is recorded and `GhostTrail` exists with a band rule over a scalar.
