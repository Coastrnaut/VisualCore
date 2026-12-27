# Specification Quality Checklist: R03-G23-05 — Aurora Geode: GLSL lighting and post-processing visual signature

**Purpose**: Validate specification completeness and quality before proceeding to planning

**Created**: 2026-12-26

**Feature**: [spec.md](../spec.md)

A ticked item was checked by the drafting agent on the text of spec.md; the lead repeats the check before installing it.
No item is open: the clarify step ruled O1 … O5 and the plan step R1 … R6 (2026-12-27).

## Content Quality

- [x] No implementation details beyond what the archived prompt demands — GLSL, the shared renderer, shared type names
      and file names appear because the prompt asks for a shader pipeline, the real renderer and "every necessary new
      file"; unbuilt files, types and constants are marked as proposals.
- [x] Focused on user value and product needs — §Product meaning and five player-facing stories; the first duty is that
      every sign stays readable.
- [x] Readable for non-specialists where it speaks of the product — stories, state cues and counterexamples use plain
      words; formulas are confined to the clarifications, the class table and the guardrails.
- [x] All mandatory sections completed — scenarios, requirements, success criteria, assumptions.

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — the five choices are ruled in §Clarifications (2026-12-27).
- [x] Requirements are testable and unambiguous — testable: yes, each has a number or a rule citation. Unambiguous:
      O1 … O5 are ruled as FR-004 … FR-007 state them.
- [x] Success criteria are measurable — SC-R03G2305-001 … 008 each name counts, bounds or byte equality.
- [x] Success criteria are technology-agnostic where the product allows — the parity, still and digest criteria name the
      renderer because the archived prompt requires real GL evidence.
- [x] All acceptance scenarios are defined — 5 stories with 3, 4, 3, 4 and 3 scenarios (17).
- [x] Edge cases are identified — among them corner spills, shared bands, returning rays, restarts, requests during a
      step, a hidden verdict, uncodable parts and shader failure.
- [x] Scope is clearly bounded — no presenter, registration, gesture, spoken description, device or iOS 26.5 run; each
      is assigned to its gate.
- [x] Dependencies and assumptions identified — the recorded R03-G23-04, the shared pieces of R03-G17-05 and R03-G19-05
      whose gates are still pending, and the step rate handed to R03-G23-06.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — see the map below.
- [x] User scenarios cover the primary flows — still picture, readability, state reading, motion and safety, quality and
      evidence.
- [x] The feature meets the measurable outcomes defined in Success Criteria — as a specification: each outcome has a
      named test or run-check; nothing is built or measured yet.
- [x] No unmarked claim of finished work — figures carry (S), (C) or (E), or stand in a section that names its mark.

Result: 16 of 16 items ticked (the last one after clarify, 2026-12-27).

| Requirement | Checked by |
|---|---|
| FR-R03G2305-001 | SC-001, SC-002 |
| FR-R03G2305-002 | SC-001, SC-006, SC-007 |
| FR-R03G2305-003 | SC-001, SC-002 |
| FR-R03G2305-004 | SC-001, SC-003, SC-004 |
| FR-R03G2305-005 | SC-003 |
| FR-R03G2305-006 | SC-001, SC-004, SC-008 |
| FR-R03G2305-007 | SC-005, SC-006 |
| FR-R03G2305-008 | SC-004, SC-005 |
| FR-R03G2305-009 | SC-001 |
| FR-R03G2305-010 | SC-006, SC-007 |
| FR-R03G2305-011 | SC-007, SC-008 |
| FR-R03G2305-012 | SC-008 |

## Notes

- The (C) figures come from a drafting model that is not stored in this directory. The plan's own model derived every
  accepted one again (research.md); its figures are marked (M).
- That model ignores what rods, lights, dots, panes and the verdict's plate hide of a badge. The plan's model added
  them: the verdict's frame hid its own badge, and R1 lowers it. Now no badge misses its limit.
- The glow band of SC-007 is a sibling bound; the model predicts 0.026 … 0.033 against 0.02. If the simulator misses
  0.02, the value is explained and no level is raised without a ruling.
