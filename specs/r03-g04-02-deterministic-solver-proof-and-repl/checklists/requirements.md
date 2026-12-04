# Specification Quality Checklist: R03-G04-02 — Harmonic Archipelago: deterministic solver, proof and replay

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

- The users are the game engineer, the level author (R03-G04-03) and the hint system (R03-G04-07). Controls, tunes,
  bridges, clearance and certificates are the game's domain vocabulary. Existing names appear only in the canonical
  overrides and the reuse requirements: `ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain`,
  `PuzzleValidator`, `LevelWitness` and the R03-G04-01 judge.
- One shared piece is a requirement under the owner's reuse ruling: the ring-turn arithmetic (FR-R03G0402-011), which
  Helix, Ripple and Prism each hold a copy of today. Every other solver part reuses R03-G03-02's shared pieces
  unchanged.
- Validation, first pass:
  - The constraint decomposition was checked against the R03-G04-01 field rule. A bridge's samples depend only on its
    two islands, and the judge solves exactly when every bridge holds and every pair keeps its clearance at all 7
    ticks.
  - The three counterexamples were checked against R03-G04-01 fixtures: ha-07-drift fails first at tick 4, and
    ha-06-shared has the shared-island exemption.
  - All items pass.
