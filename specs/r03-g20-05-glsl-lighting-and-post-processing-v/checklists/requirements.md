# Specification Quality Checklist: R03-G20-05 — Time-Lock Labyrinth: GLSL lighting and post-processing visual signature

**Purpose**: Validate specification completeness and quality before proceeding to planning

**Created**: 2026-12-26

**Feature**: [spec.md](../spec.md)

A ticked item was checked by the drafting agent on the text of spec.md; the lead repeats the check before installing it.

## Content Quality

- [x] No implementation details beyond what the archived prompt demands — GLSL, the shared renderer, file names and
      type names appear because the prompt asks for a shader pipeline, the real renderer and "every new file"; they are
      marked as proposals.
- [x] Focused on user value and product needs — §Product meaning and five player-facing stories come first.
- [x] Readable for non-specialists where it speaks of the product — stories, state cues and counterexamples use plain
      words; formulas are confined to the class table and the guardrails.
- [x] All mandatory sections completed — scenarios, requirements, success criteria, assumptions.

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — five open points stand at the end, each with options and a
      recommendation that the text already follows.
- [x] Requirements are testable and unambiguous — FR-R03G2005-001 … 012; every state has a formula or a rule citation.
- [x] Success criteria are measurable — SC-R03G2005-001 … 008 each name counts, bounds or byte equality.
- [x] Success criteria are technology-agnostic where the product allows — the GL stills, parity and digest criteria name
      the renderer because the archived prompt requires real GL evidence.
- [x] All acceptance scenarios are defined — 5 stories with 3 scenarios each (15).
- [x] Edge cases are identified — 19, among them waits, swaps, a contact after the hold, a caught run on the exit, loop
      wraps, uncodable parts and shader failure.
- [x] Scope is clearly bounded — no presenter, registration, camera, gesture, scrub, spoken description or iOS 26.5 run;
      each is assigned to its gate.
- [x] Dependencies and assumptions identified — the record of R03-G20-04, the three pieces installed by R03-G17-05 and
      R03-G19-05, and the hand-over to R03-G20-06.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — see the map below.
- [x] User scenarios cover the primary flows — still picture, ghost trails, state reading, motion and safety, quality
      and evidence.
- [x] The feature meets the measurable outcomes defined in Success Criteria — as a specification: each outcome has a
      named test or run-check; nothing is built or measured yet.
- [x] No unmarked claim of finished work — files, constants and types of this gate are proposals; figures carry (S), (C)
      or (E), or stand in a section that names its mark.

| Requirement | Checked by |
|---|---|
| FR-R03G2005-001 | SC-001, SC-007 |
| FR-R03G2005-002 | SC-001, SC-005, SC-008 |
| FR-R03G2005-003 | SC-002, SC-003, SC-005 |
| FR-R03G2005-004 | SC-002, SC-003, SC-005 |
| FR-R03G2005-005 | SC-001, SC-002, SC-003 |
| FR-R03G2005-006 | SC-003, SC-005, SC-007 |
| FR-R03G2005-007 | SC-001, SC-004 |
| FR-R03G2005-008 | SC-003, SC-004 |
| FR-R03G2005-009 | SC-001 |
| FR-R03G2005-010 | SC-005, SC-006, SC-007 |
| FR-R03G2005-011 | SC-007, SC-008 |
| FR-R03G2005-012 | SC-008 |

## Notes

- The (C) figures come from a drafting script that imports the independent models of R03-G20-04 and R03-G19-05. This
  gate's own model has not run; it re-derives each figure before a test relies on it.
- Not predicted: pixel areas, the glow band's gain, flashes on pixels, uniform vector counts and the look digest. If the
  glow band misses 0.02, the glow setting or the levels change before the digest is pinned.
- `/speckit-clarify` settles the five open points; a different answer to points 2 … 5 changes FR-005, FR-006 or FR-007
  and the tests named for them; point 1 changes FR-012 and the file list only.
- Implement cannot start before R03-G20-04 is recorded and the three shared pieces are in the API baseline.
