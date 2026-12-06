# Specification Quality Checklist: R03-G07-01 — Bessel Fountain domain rules and normalized action contract

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-06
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

- The users are the game engineer and the player. The basin, rings, the jet and the rim, slots (fixed, amplitude,
  full), mode and level dials, drum modes, the pump, crowns and lids are the game's domain vocabulary. Existing names
  appear only in the canonical overrides, the reuse requirements and the success criteria that prove the reuse
  (`RingTurns`, `PuzzleRules`, `PuzzleValidator`, `ProductSearch`, `RefutationChecker`, `CanonicalJSON`,
  `CurriculumText`, `StableHash`, `ReasonCodedError`, R03-F07, R03-G01-01 … R03-G06-01), as in the R03-G06-01 model.
  Proposed file paths appear only in "Proposed files", which the archived prompt requires.
- Every shared VisualCore type the spec names was read in committed code on 2026-12-06 (paths given in the canonical
  overrides). No drum-mode table exists in VisualCore (`StandingMode` is a string's sine mode), and the spec proposes
  the game-free lift instead of naming a missing type.
- The archived prompt's required contents are all present: 5 user stories, 12 functional requirements, 8 success
  criteria, the input schema, nonfunctional guardrails (limits, determinism, no renderer-owned truth), impossible
  states, the replay strategy, the invalid-action response, UI behaviour, limits, 3 real counterexamples, code-only
  procedural art acceptance (actual GL screenshots in R03-G07-04 and later), source provenance, exit gates,
  traceability to the two prior completions, every new file and the duplicate-rejection conditions.
- The decisions recorded at specify fixed fourteen things, each an assumption with its rejected options, so no
  clarification marker was needed: the integer profile of R + 1 rings; the pinned J₀ mode table; the reading of the
  source's u(t) as the crest of drum modes with sign phases; slot kinds; the pump; crowns; lids and their exact
  swept-segment reduction; the 6-tick hold as glow; move cost; the normalized action; the commit outcome; the reported
  reason; the puzzle contract; the clarify scope.
- The fixture (63 settings, unique, 3-move witness) and the three counterexamples (10, 13 and 75 settings) were
  enumerated independently on 2026-12-06; the mode table has no entry within 10⁻⁶ of a rounding boundary.
- Validation iteration 1: every item passes.
