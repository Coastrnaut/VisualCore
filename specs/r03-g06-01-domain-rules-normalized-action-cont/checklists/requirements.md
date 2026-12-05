# Specification Quality Checklist: R03-G06-01 — Gradient Locksmith domain rules and normalized action contract

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-05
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

- The users are the game engineer and the player. The lock, the core, wheels, sectors, spokes, paintings, offsets,
  turns, gears (driver and sign), seams, pins and the unique-neighbour exclusion are the game's domain vocabulary.
  Existing names appear only in the canonical overrides, the reuse requirements and the success criteria that prove
  the reuse (`HueStep`, `HueGlyph`, `CellGrid`, `RingTurns`, `PuzzleRules`, `PuzzleValidator`, `ProductSearch`,
  `RefutationChecker`, `StableHash`, `ReasonCodedError`, R03-F07, R03-G01-01 … R03-G05-01), as in the R03-G05-01
  model. Proposed file paths appear only in "Proposed files", which the archived prompt requires.
- Every shared VisualCore type the spec names was read in committed code on 2026-12-05 (paths given in the canonical
  overrides). No shared "certified fixture" or gear-train type exists, and the spec says so instead of naming one.
- The archived prompt's required contents are all present: 5 user stories, 12 functional requirements, 8 success
  criteria, the input schema, nonfunctional guardrails (limits, determinism, no renderer-owned truth), impossible
  states, the replay strategy, the invalid-action response, UI behaviour, limits, 3 real counterexamples, code-only
  procedural art acceptance (actual GL screenshots in R03-G06-04 and later), source provenance, exit gates,
  traceability to the two prior completions, every new file and the duplicate-rejection conditions.
- The decisions recorded at specify fixed eleven things, each an assumption with its rejected options, so no
  clarification marker was needed:
  - the truth as integer offsets modulo S on a wheels × spokes face, with no geometry;
  - the wheel kinds (fixed core, free, geared with driver and sign) and the gear propagation;
  - the painting rules (neighbouring sectors differ, aperiodic);
  - the pins as the target spectral pattern (δ 1 … 11);
  - the static 8-tick hold (no wait timer);
  - the move cost (a turn is 1 move however many wheels it drags);
  - the normalized action (gesture quantization belongs to R03-G06-06);
  - the commit outcomes;
  - the single reason order;
  - the puzzle contract's state and moves;
  - the scope of the archived clarify list (schema only).
- The certified fixture and the three counterexamples carry concrete values. They were checked by an independent
  enumeration of every setting outside the repository (unique open setting and fewest moves for the fixture and
  counterexamples 1 and 3; no open setting for counterexample 2); the spec labels them proposals whose tests are the
  evidence.
- No new shared VisualCore declaration is required (FR-R03G0601-012, SC-R03G0601-008); the plan may still lift the
  gear propagation if its read-only catalogue check finds a second game that would copy it.
- Validation, first pass: all items pass. Lines are at most 120 characters outside tables, LF endings, no e-mail
  address, absolute user path or UUID.
