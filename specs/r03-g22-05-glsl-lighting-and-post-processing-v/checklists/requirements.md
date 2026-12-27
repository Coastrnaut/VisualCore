# Specification Quality Checklist: R03-G22-05 — Moire Observatory: GLSL lighting and post-processing visual signature

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — the archived prompt asks for a GLSL ES pipeline over the
  built VisualCore adapters, so the spec names the shared pieces to reuse (§Reuse, CLAUDE.md rule 13), as accepted in
  R03-G16-05. Every unbuilt type, file and value is marked a proposal.
- [x] Focused on user value and business needs — finding stars, reading the moiré, calm lines, readable dials, safety.
- [x] Written for non-technical stakeholders — each story opens in plain language; formulas stand in the clarifications,
  schema and class tables.
- [x] All mandatory sections completed — 5 stories, edge cases, 12 functional requirements, key entities, 8 success
  criteria.

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — the five open points were ruled in the clarify session of
  2026-12-27, with rejected alternatives.
- [x] Requirements are testable and unambiguous — widths, sizes, caps, contrasts, shares and frame counts are numbers.
- [x] Success criteria are measurable — counts (333 settings, 882 stars, 510 stars, 391 edits), bounds (3.0, 4.5, 0.487,
  0.25, 10 %, 2/255, 3 flashes) and view sizes are given.
- [x] Success criteria are technology-agnostic (no implementation details) — stated as pixels, luminance, counts,
  digests and flashes; runtimes are named because the repository's evidence rules require it.
- [x] All acceptance scenarios are defined — 3 per story, 15 in all.
- [x] Edge cases are identified — 20 cases, from skies without a star to an interrupted change.
- [x] Scope is clearly bounded — input, camera, guide texts, saves and the presenter are later gates; iOS 26.5 is the X
  gate's; devices wait for ImplementationLock-100.
- [x] Dependencies and assumptions identified — R03-G22-03 and R03-G22-04, the unrecorded gates of two adopted pieces,
  the window share's lift rule, §Assumptions.

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — FR-001, 002, 009 → SC-006; FR-003 → SC-003; FR-004 →
  SC-002; FR-005 → SC-001; FR-006 → SC-004, SC-008; FR-007, 008 → SC-005; FR-010 → SC-006, SC-007, SC-008; FR-011 →
  SC-008; FR-012 → the plan's copy check and the exit gates.
- [x] User scenarios cover primary flows — finding a star, reading fringes, small views, turning a dial, safe and
  adaptive drawing.
- [x] Feature meets measurable outcomes defined in Success Criteria — a prediction for the drafted numbers, not a
  result: the drafting model meets the host halves of SC-001 to SC-004; SC-005 … SC-008 are unproved until implement.
- [x] No implementation details leak into specification — beyond the named reuse constraints and marked proposals.

## Notes

- Validated 2026-12-27 on the draft. No build, Swift or GL run supports any figure; each is marked (S), (C), (M) or (E).
- The clarify step settled the five open points on 2026-12-27; the plan re-derived the figures that tests rely on with
  the gate's own model, and its rulings R1 … R11 stand in the spec. The checklist step ([look.md](look.md)) corrected
  the spec again and added three edge cases.
