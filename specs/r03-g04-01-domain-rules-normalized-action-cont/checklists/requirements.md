# Specification Quality Checklist: R03-G04-01 — Harmonic Archipelago domain rules and normalized action contract

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-04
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

- The users are the game engineer and the player. Islands, oscillators, modes, phases, bridges, stepping stones, storm
  volumes and clearance are the game's domain vocabulary. Existing names appear only in the canonical overrides and the
  reuse requirements (R03-F03 `HarmonicKernel`, `SegmentDistance`, R03-F07, `StableHash`, R03-G01-01 … R03-G03-01).
- The clarifications of 2026-12-04 fixed six things:
  - the bridge as a standing wave pinned at its anchors, and its exact kernel form;
  - the controls and move costs;
  - the 7-tick membrane clock and its drift;
  - segment-based contact, where "uncertain" goes against the player;
  - the single reason order;
  - the puzzle contract's state and moves.
- Two shared VisualCore pieces are requirements under the owner's reuse ruling: the standing mode (FR-R03G0401-004) and
  the course judgement (FR-R03G0401-005). Harmonic Helix adopts the course judgement with every pin unchanged.
- Validation, first pass:
  - Three wordings were corrected before the checklist was ticked: the duplicate table's R02 codes, Ripple Clockwork's
    pitch, and the pinned ends. The anchors are now samples by definition, because the kernel does not promise an exact
    0 at a half turn.
  - All items pass.
