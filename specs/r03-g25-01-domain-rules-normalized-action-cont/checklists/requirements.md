# Specification Quality Checklist: R03-G25-01 — Geode Locksmith: domain rules and normalized action contract

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-23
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

- As in the earlier rule-kernel features (R03-G15-01 … R03-G24-01), the spec names the shared VisualCore pieces it
  reuses and the proposed files because the archived prompt requires "every new necessary file" and reuse of the
  built adapters; these are proposals, and the user-facing rules (decisions 1 … 9) stand on their own.
- The state is small (R ring turns, one cut; at most 9,072 states) and nothing is stored but the turns and the cut.
  Two design choices were made in the model before writing: the cut's offset stops at −R and R instead of wrapping,
  so a cut never jumps from laying open the whole geode to laying open one row; and the core holds no crystal, so a
  turn always keeps a crystal on its own ring and rings never collide.
- Every count in the spec (1,080 states, 1,071 missing and 8 excess, the 12 shortest sequences, the counterexample
  tallies) comes from an independent enumeration outside the repository; the tests written in this feature are the
  only evidence.
