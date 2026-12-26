# Specification Quality Checklist: R03-G19-05 — Pendulum Timeglass: GLSL lighting and post-processing visual signature

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — the archived prompt asks for a GLSL ES pipeline over
  the already built VisualCore adapters, so the spec names the shared pieces it must reuse (§Reuse, rule 13); these
  are reuse constraints of this repository, not free implementation choices, as accepted in R03-G09-05 and
  R03-G16-05. Every unbuilt type, file, uniform and value is marked a proposal.
- [x] Focused on user value and business needs — §Product meaning and the five stories describe what the player
  sees (brass machinery, glass bobs and shadows, ghosts with sand and glass sides, lit marks and rings, reversible
  motion between ticks) and why.
- [x] Written for non-technical stakeholders — each story opens in plain language; formulas are confined to the
  clarifications, input schema, classes and model sections.
- [x] All mandatory sections completed — user scenarios with 5 stories and 17 edge cases, 12 functional
  requirements, key entities, 8 success criteria.

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — none was used; five open points carry recommended answers that the
  draft already assumes (tick-blend lift, opaque fade, echo band rule, transition scope, glowing classes), for clarify
  to confirm.
- [x] Requirements are testable and unambiguous — each FR names its state source, cap or threshold and its check;
  the glowing range 0.55 … 0.96, the caps, the reversibility rule and the band rule are stated as numbers.
- [x] Success criteria are measurable — counts (5 of 5 stills, 2 of 2 runtimes, 3 of 3 platforms, 200 scenes, 20
  parity grids, ≥ 12 refusals, every adjacent tick pair of 100 runs at N 16 … 20), thresholds (2/255, 0.5 px, 1e-12,
  0.02, 5 %, 0.25, 0.55 … 0.96, 3 flashes per 60 frames) and time limits (459 s).
- [x] Success criteria are technology-agnostic (no implementation details) — they are stated as pixels, luminance,
  counts, digests, positions and flashes; the shared test helpers are named only as the measuring instruments of
  earlier gates.
- [x] All acceptance scenarios are defined — 3 Given/When/Then scenarios per story, 15 in all.
- [x] Edge cases are identified — 17 cases, from one-pendulum levels and an always-held bob to the swap contact
  (pt-058), a contact after synchronisation (pt-049), the 121-tick run and code failures.
- [x] Scope is clearly bounded — camera, gestures, scrub pacing, spoken descriptions, persistence and the presenter
  are R03-G19-06 … 08; the visual replay golden is R03-G19-09; device timing waits for ImplementationLock-100; the
  lift is limited to the tick blend (open point 1).
- [x] Dependencies and assumptions identified — R03-G19-03 and R03-G19-04 (traceability, commits and file:line
  citations), the committed shared pieces at HEAD `c2a675fc2`, the opaque-only shared drawing, §Assumptions.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — FR-001 … 012 map to SC-001 … 008 and the story
  scenarios (FR-001/003 → US1, SC-001/002; FR-002 → SC-001/008; FR-004 → US2, SC-003/005; FR-005 → US3, SC-003/005;
  FR-006 → US4, SC-004/006; FR-007 → SC-003; FR-008 → SC-001; FR-009 → US4, SC-005/006; FR-010 → US5, SC-007;
  FR-011 → SC-007/008; FR-012 → SC-008).
- [x] User scenarios cover primary flows — lit machinery, ghosts, dials, marks and verdict, reversible transitions
  with safe glow, adaptive quality with real stills.
- [ ] Feature meets measurable outcomes defined in Success Criteria — partly: the reversibility count (176 of 11,400
  for the rejected form), the curriculum facts and the band rule were computed while drafting, but the class ranges,
  run lengths, state counts, uniform vectors and the look digest wait for the independent model
  (`.autonomy/private/lead-scripts/g1905`, §Model predictions, last item), which is a precondition of clarify.
- [x] No implementation details leak into specification — beyond the named reuse constraints and the marked
  proposals (see the first item).

## Notes

- Validated 2026-12-26 in one pass after two line rewraps and one correction (no package manifest exists yet for
  Pendulum Timeglass, so the lesson was reworded); lines ≤ 120 characters except table rows, LF endings, no absolute
  home paths, session paths, UUIDs or e-mail-like strings.
- 15 of 16 items pass; the open item is the independent model, which the R03-G16-05 practice ran before its specify
  commit (prediction digest there `4e91f8f7…`); here it is listed as a precondition of clarify.
- Items marked incomplete require spec updates before `/speckit-clarify` or `/speckit-plan`.
