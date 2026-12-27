# Specification Quality Checklist: R04-F05 — Shader variant compilation and emissive pass (Round 4)

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — see note 1
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders — see note 1
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — see note 4
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable — see note 3
- [x] Success criteria are technology-agnostic (no implementation details) — see note 2
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria — see note 5
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria — as a target; nothing is built
- [x] No implementation details leak into specification — see note 1

## Notes

1. The users are engineers who call shared code, so the spec names existing types, proposed names, formulas and files,
   as the R04-F03 and R04-F04 specs did. The lead ticked the boxes with that reading (2026-12-27).
2. SC-R04F05-006 and SC-R04F05-008 name the iOS 27.2 simulator and the GL path, because the prompt asks for real GL
   pictures. Same reading as note 1.
3. The computed values in SC-R04F05-002, 003 and 005 come from one small calculation made for the draft. The plan
   repeats them with an independent Python model before a test pins them. No digest is predicted yet.
4. Five open points (O1 … O5) are listed with a recommendation and rejected alternatives. They are for
   `/speckit-clarify`; the requirements are written as if every recommendation is accepted.
5. Map of requirements to proof:

| Requirement | Proof |
|---|---|
| FR-R04F05-001 | SC-007; `audit-probe`, `audit-names` |
| FR-R04F05-002, 003 | SC-001; `parity-27-x`; still 1 |
| FR-R04F05-004 | SC-002, 006; `host-shader`; still 2 |
| FR-R04F05-005 | SC-003, 006; `host-shader`; still 3 |
| FR-R04F05-006 | SC-004, 006; `host-shader`; still 4 |
| FR-R04F05-007, 008 | SC-005, 006; `host-effects`, `effects-27-x`; stills 5 and 6 |
| FR-R04F05-009 | `host-parameters` |
| FR-R04F05-010 | SC-006; `includes-unchanged`, `parity-27-x` |
| FR-R04F05-011 | SC-007; `games-unchanged`, `api`, `reference-1`, `reference-2-x` |
| FR-R04F05-012 | SC-008; `stills-27-x`, `docs`, `render`, `catalog` |
| FR-R04F05-013 | SC-009; `parity-27-x`, `litpart-27-x`, `games-input-27-x`, `games-lit-27-x`, `games-marks-27-x`, `games-seams-27-x`, `highlight-stills-equal` |

6. Counts: 6 user stories, 13 functional requirements, 9 success criteria, 4 counterexamples, 6 stills, 5 open points
   (corrected at analyze, 2026-12-27).
   Callers per piece: P1 25, P2 10, P3 5, P4 5, P5 7, P6 7 (two or more each, rule 13).
7. For the plan to confirm: that no stored look digest changes when the pass schema gains `key`; that ANGLE keeps P2
   within 2/255 near the critical angle, where rounding may switch a channel between refraction and reflection (the
   parity grid should leave a small gap there); which CI job runs the new simulator suites.
