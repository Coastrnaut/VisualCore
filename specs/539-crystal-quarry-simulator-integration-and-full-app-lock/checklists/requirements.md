# Specification Quality Checklist: R02-G24-09 — Crystal Quarry: simulator integration and full app lock

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-11-29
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

- Validated 2026-11-29 inside /speckit-specify in one pass. The identifier names, the interface test group, the stored
  examples and the win text are settled in /speckit-clarify.
- Choices left for /speckit-clarify (three, each with the proposed answer):
  1. **Interface test namespace and group key:** namespace `CQ`
     (`Apps/VisualCore/Tests/UI/CrystalQuarry/CQSupport.swift`, `CQPlayUITests`, `CQReplayUITests`) as a new
     serial chunk `g4` of `release_check.py`. Both checked free on 2026-11-29 (keys in use run to `f4`; no `CQ`
     class or folder); recheck the key's uniqueness before naming it, and run `xcodegen generate` after adding the
     folder.
  2. **Stored earlier-schema examples:** `CrystalQuarryExperienceCore.schemaOneExample()` (schema 1 `{level, records}`:
     a play of level 1 with one accepted action other than the certified split, unwon and still planning) and
     `schemaTwoExample()` (schema 2: progress, campaign mode, tutorial done, level 1 solved with more actions spent
     than certified and fewer than 3 stars, no trace), built in the Core (`CrystalQuarrySchemaExamples.swift`, after
     `ErosionPainterSchemaExamples`), registered with `examples:`; both restore into schema 3 with progress kept and
     the result unverified (feature 537's reconciliation). The registration's comment ("Snapshot schema 1") is
     corrected.
  3. **How level 1's certified plan is driven:** from the witness (`docs/games/crystal-quarry/levels/001.witness.json`:
     5 × 4 rock, budget 9, tutorial; `split (2, 0)`, `lift (2, 0)`, `commit`), the test dismisses the tutorial, checks
     the `plane` value shows the level's first plane (no plane change), presses Column + until `column` reads column 3
     (row stays 1), presses Split (counted when actions left go 9 → 8) and Lift (8 → 7), then Commit, and reads "Won"
     and "Best: 3 of 3 stars". The plan is pinned in `CQ` and checked against the Core by an app unit test.
