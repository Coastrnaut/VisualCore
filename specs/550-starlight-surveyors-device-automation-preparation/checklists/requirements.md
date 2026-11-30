# Specification Quality Checklist: R02-G25-10 — Starlight Surveyors: device automation preparation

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

- Validated 2026-11-30 on the first pass. File names, script names and the check's output line appear only where the
  device-row contract of feature 310 fixes them (as in feature 540); they name the contract, not a design choice.
- Each FR maps to a test: FR-001 and FR-003 to the check's PASS on the real definition (SC-001); FR-004 to the defect
  self-tests (SC-002); FR-006 to the release-check step test; FR-002 and FR-007 to the plan review of User Story 2
  (SC-005); FR-005 to SC-003.
- Dependencies: features 545 … 549 recorded first (541 … 547 are recorded at this writing; 548 is under implementation
  and 549 has its tasks); UA-F13 writes the campaign script; ImplementationLock-100 precedes any device row (SC-004 is a
  {device} item).
- Choices of this draft for /speckit-clarify to settle, modelled on feature 540 as built:
  1. Rows STS-D1 … STS-D9 with feature 540's coverage split plus one row: STS-D1 launch and first frame; STS-D2 frame
     pacing and frame time per tier (T-R02G2503-012, T-R02G2508-012); STS-D3 memory, thermal state and the stress
     session (T-R02G2508-012); STS-D4 touch feel and latency (T-R02G2504-012); STS-D5 sound and haptics with one
     refused action and STS-D6 VoiceOver, non-gating (both T-R02G2506-011; STS-D6 also the VoiceOver part of
     T-R02G2505-011); STS-D7 progress across a real termination (T-R02G2507-013); STS-D8 panel journeys
     (T-R02G2509-013); STS-D9 the teaching panel's layout on iPhone and iPad, legibility and the hint search's frame
     cost (T-R02G2505-011), gating. The alternative, folding T-R02G2505-011 into STS-D6 alone, would leave its layout
     and frame-cost parts under a non-gating row, so a separate gating row is proposed.
  2. The device scenario set is the 11 standard and game scenarios plus `fixture-level-1-solved` (12); the acceptance
     rows and the other two fixtures stay simulator-only.
  3. The release step is `device-rows-r02-g25` (not yet in `scripts/release_check.py`) and the self-test class is
     `StarlightSurveyorsDeviceRowsCheckTests` in `scripts/test_scripts.py`; the definition and plan are
     `docs/apps/starlight-surveyors/device-rows.json` and `docs/apps/starlight-surveyors/device-campaign.md`.
  4. Level 1 rows use feature 549's pinned certified plan (Turn X +, Turn Z -, Zoom -, Lock, Commit; 3 of 9 actions;
     "Won", "Best: 3 of 3 stars"; replay "Step 5 of 5"); the refused action of STS-D5 is an Unlock with no checkpoint
     locked (the kernel's `r02-g25.action` refusal, spoken with the error haptic); the failure is an immediate Commit
     (`unfinished`, the warning haptic).
