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
  requirements, key entities, 9 success criteria.

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — none was used; the five open points (tick-blend lift, opaque fade, echo
  band rule, transition scope, glowing classes) were settled by `/speckit-clarify` on 2026-12-26, with nine model
  corrections M1 … M9 (§Clarifications, clarify session).
- [x] Requirements are testable and unambiguous — each FR names its state source, cap or threshold and its check; the
  glowing range 0.55 … 0.96 at rest and the half-present values, the caps, the reversibility rule and the band rule are
  stated as numbers.
- [x] Success criteria are measurable — counts (5 of 5 stills, 1 runtime here and 1 at X-R03-G19, 200 scenes, 20
  parity grids, ≥ 12 refusals, every adjacent tick pair of 100 runs at N 16 … 20), thresholds (2/255, 0.5 px, 1e-12,
  0.02, 5 %, 0.25, 0.55 … 0.96, 3 flashes per 60 frames) and time limits (459 s).
- [x] Success criteria are technology-agnostic (no implementation details) — they are stated as pixels, luminance,
  counts, digests, positions and flashes; the shared test helpers are named only as the measuring instruments of
  earlier gates.
- [x] All acceptance scenarios are defined — 3 Given/When/Then scenarios per story, 15 in all.
- [x] Edge cases are identified — 17 cases, from one-pendulum levels and an always-held bob to the swap contact
  (pt-058), a contact after synchronisation (pt-049), the 121-tick run and code failures.
- [x] Scope is clearly bounded — camera, gestures, scrub pacing, spoken descriptions, persistence and the presenter are
  R03-G19-06 … 08; the visual replay golden is R03-G19-09; device timing waits for ImplementationLock-100; the lift is
  limited to the tick blend (clarify Q1).
- [x] Dependencies and assumptions identified — R03-G19-03 and R03-G19-04 (traceability, commits and file:line
  citations), the committed shared pieces at HEAD `c2a675fc2`, the shared drawing's opaque path (R03-G18-05's planned
  translucent classes are not needed, clarify Q2), §Assumptions.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — FR-001 … 012 map to SC-001 … 009 and the story
  scenarios (FR-001/003 → US1, SC-001/002, and FR-003 → SC-009; FR-002 → SC-001/008; FR-004 → US2, SC-003/005; FR-005 →
  US3, SC-003/005; FR-006 → US4, SC-004/006; FR-007 → SC-003; FR-008 → SC-001; FR-009 → US4, SC-005/006; FR-010 → US5,
  SC-007; FR-011 → SC-007/008; FR-012 → SC-008).
- [x] User scenarios cover primary flows — lit machinery, ghosts, dials, marks and verdict, reversible transitions
  with safe glow, adaptive quality with real stills.
- [x] Feature meets measurable outcomes defined in Success Criteria — the spec carries the independent model's numbers
  (prediction digest `fd0873c8…`, clarify extension `409aae29…`), and every threshold a model can decide is met by them:
  glowing classes 0.5691 … 0.9556 at rest inside 0.55 … 0.96, no class above its cap, every class but the exempt shadows
  above the backdrop on its top faces, 0 code, band and mirrored-frame mismatches, at most 19 of 32 uniform vectors.
  What only the GL path can show (2/255 parity, 0.5 px, the 0.02 glow band, flashes, leaks, stills) has no prediction
  and is measured at implement.
- [x] No implementation details leak into specification — beyond the named reuse constraints and the marked
  proposals (see the first item).

## Notes

- Validated 2026-12-26 in one pass after two line rewraps and one correction (no package manifest exists yet for
  Pendulum Timeglass, so the lesson was reworded); lines ≤ 120 characters except table rows, LF endings, no absolute
  home paths, session paths, UUIDs or e-mail-like strings.
- Re-evaluated at clarify on 2026-12-26: 16 of 16 items pass. The item open at specify was the independent model; it ran
  before clarify, its six self-checks pass, and its nine corrections are applied in the spec.
- Corrected at analyze on 2026-12-26: 9 success criteria (SC-009 came with A5 at checklist); 16 of 16 items still pass.
- Items marked incomplete require spec updates before `/speckit-clarify` or `/speckit-plan`.
