# Specification Quality Checklist: R02-G25-09 — Starlight Surveyors: simulator integration and full app lock

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-11-30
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

- Validated 2026-11-30 inside /speckit-specify in one pass: 9 functional requirements, 7 success criteria (one
  {device}), 3 user stories with 9 acceptance scenarios, 13 edge cases, no clarification marker. The file and
  type names in the input's facts block are grounding from committed code, kept as in feature 539; the requirements
  and success criteria name outcomes. The identifier names, the interface test group, the stored examples and the win
  text are settled in /speckit-clarify.
- Choices left for /speckit-clarify (three, each with the proposed answer):
  1. **Interface test namespace and group key:** namespace `STS`
     (`Apps/VisualCore/Tests/UI/StarlightSurveyors/STSSupport.swift`, `STSPlayUITests`, `STSReplayUITests`) as a new
     serial chunk `h4` of `release_check.py`, pinned by `test_starlight_surveyors_ui_chunk`. Both checked free on
     2026-11-30 (keys in use run to `g4`; `SS` and `SC` are taken; no `STS` class, folder or helper); recheck the key's
     uniqueness before naming it, and run `xcodegen generate` after adding the folder.
  2. **Stored earlier-schema examples:** `StarlightSurveyorsExperienceCore.schemaOneExample()` (schema 1 `{level,
     records}`: a play of level 1 with one accepted action outside the certified plan — a turn of gimbal x down,
     `gimbal.turn [0, −1]`, x 47 → 46 steps, one action spent, still playing, unwon) and `schemaTwoExample()` (schema
     2: progress with frontier 2, campaign mode, tutorial done, level 1 solved with 4 actions spent, one above the
     certified length of 3, so 2 stars, no trace), built in the Core (`StarlightSurveyorsSchemaExamples.swift`, after
     `CrystalQuarrySchemaExamples`, envelope seed 3 549, step 0), registered with `examples:`; both restore into
     schema 3 with progress kept and the result unverified (feature 547's reconciliation). The registration's comment
     ("Snapshot schema 1") is corrected.
  3. **How level 1's certified plan is driven:** from level 1's witness
     (`docs/games/starlight-surveyors/levels/001.witness.json`: budget 9, tutorial, turnable x and z, zoom settings 8
     and 10), the test dismisses the tutorial, presses Turn X + until `gimbal-x` reads 240° (actions left 9 → 8),
     Turn Z − until `gimbal-z` reads 275° (8 → 7),
     Zoom − until `zoom` starts "2×" (7 → 6), checks Lock's value ends "would pass", presses Lock (Unlock's value "1 of
     1 checkpoints locked"), then Commit, and reads "Won" and "Best: 3 of 3 stars"; the replay steps until "Step 5 of
     5". The plan is pinned in `STS` and checked against the Core by an app unit test (FR-R02G2509-008). The
     identifier test (`StarlightSurveyorsIdentifierTests`) expands the four gimbal templates over x, y and z.
