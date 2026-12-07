# Specification Quality Checklist: R03-G08-01 — Phase Prism domain rules and normalized action contract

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

- The users are the game engineer and the player. Lanes, layers, chambers (arm, phase dial), packets (source,
  harmonic), beads, traps and the move budget are the game's domain vocabulary. Existing names appear only in the
  canonical overrides, the reuse requirements and the success criteria that prove the reuse (`RingTurns`,
  `PuzzleRules`, `PuzzleValidator`, `ProductSearch`, `RefutationChecker`, `CanonicalJSON`, `CurriculumText`,
  `StableHash`, `ReasonCodedError`, `ReachableDigest`), as in the R03-G07-01 model. Proposed file paths appear only in
  "Proposed files", which the archived prompt requires.
- Every shared VisualCore type the spec names was read in committed code on 2026-12-06. No exact quarter-phase
  amplitude type exists in VisualCore (only `ExactPolytope`'s rationals), and the spec proposes the game-free lift
  instead of naming a missing type.
- The archived prompt's required contents are all present: 5 user stories, 12 functional requirements, 8 success
  criteria, the input schema, nonfunctional guardrails (limits, determinism, no renderer-owned truth), impossible
  states, the replay strategy, the invalid-action response, UI behaviour, limits, 3 real counterexamples, code-only
  procedural art acceptance (actual GL screenshots in R03-G08-04 and later), source provenance, exit gates,
  traceability to the two prior completions, every new file and the duplicate-rejection conditions.
- The decisions recorded at specify fixed nine things, each an assumption with its rejected options, so no
  clarification marker was needed: quarter-turn phases; the coupler; the harmonic coupling of chambers; independent
  packets; full beads and dark traps; beads in order; the 8-tick hold as a static steady state; the failure order; the
  settings bound.
- The fixture (192 settings, unique, 3-move witness of one step of each kind) and the three counterexamples (4 and 16
  settings for counterexample 1, the fixture's 192 for 2, 16 for 3) were enumerated independently on 2026-12-06.
- Validation iteration 1: every item passes.
