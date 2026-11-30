# Requirements Quality Checklist: UA-F12 ImplementationLock-100

**Purpose**: Unit tests for the requirements of feature 198 (lock run, manifest, ledger rule, staleness, device guard)
**Created**: 2026-11-30
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-30, following feature 197's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Completeness

- [x] CHK001 Is every acceptance item of the brief (1)–(6) mapped to at least one functional requirement and one success
  criterion? [Traceability, Spec §FR-U12-001 … 017; SC-U12-001 … 007]
- [x] CHK002 Is every step the lock must rerun named (host, package, shaders, UI, scenarios, audits, release scan), and
  is the endurance exception stated with its reason? [Completeness, Spec §FR-U12-004; Canonical overrides]
- [x] CHK003 Are all manifest fields defined, including per-experience evidence hashes, purchase results and the
  pending-hardware list? [Completeness, Spec §FR-U12-008; data-model.md]
- [x] CHK004 Is every absorbed source requirement listed as adopted, adapted or superseded with a reason?
  [Traceability, Spec §Absorbed source requirements]

## Clarity

- [x] CHK005 Is "fresh derived data" defined concretely (which folders are discarded, which state is ignored)?
  [Clarity, Spec §Clarifications Q3; FR-U12-003]
- [x] CHK006 Is "tracked app or framework source" defined by paths, with the excluded kinds named? [Clarity, Spec
  §Clarifications Q4; FR-U12-015]
- [x] CHK007 Is the split between what this feature runs on the real repository and what `LOCK-FREE-50` runs stated
  unambiguously? [Clarity, Spec §Clarifications Q2; FR-U12-019]

## Consistency

- [x] CHK008 Do the counts (100 = 50 free + 50 premium; free 50; premium 50) agree across the spec, data model and
  contract? [Consistency, Spec §FR-U12-009; data-model.md; contracts/lock-cli.md]
- [x] CHK009 Is the manifest naming consistent between FR-U12-008, the clarifications and the contract? [Consistency,
  Spec §Clarifications Q5]

## Measurability

- [x] CHK010 Are the validation failures enumerated so that each can be shown by one named test (at least 12)?
  [Measurability, Spec §SC-U12-005; contracts/lock-cli.md]
- [x] CHK011 Is the 540 s piece bound and the 10 s test bound stated as numbers? [Measurability, Spec §SC-U12-003,
  SC-U12-008]

## Lifecycle and failure coverage

- [x] CHK012 Are interruption, a moving commit, crashes, corrupted or newer manifests and concurrent runs each given
  a defined outcome? [Coverage, Spec §Edge Cases]
- [x] CHK013 Is the re-lock procedure, including keeping earlier revisions, specified? [Recovery, Spec §FR-U12-017]

## Privacy, no advertising, accessibility, devices

- [x] CHK014 Does the spec forbid hardware identifiers, user names, home paths and secrets in the manifest and report?
  [Privacy, Spec §FR-U12-022]
- [x] CHK015 Is it stated that the lock adds no app code, no advertising or network path, and that system
  accessibility audits stay with the device campaign? [Constraints, Spec §FR-U12-021; Canonical overrides]
- [x] CHK016 Is the simulator/device split explicit: no device contact, device-only and owner-only items none, and
  the hardware-pending list limited to named capabilities with device tasks? [Scope, Spec §FR-U12-011, FR-U12-016]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- Fourteen items passed on the clarified spec; two failed first and were corrected in the spec: CHK014 (no rule
  kept identifiers and home paths out of the manifest; FR-U12-022 added, which also keeps the pre-push scan passing)
  and CHK012 (concurrent runs had no defined outcome; an edge case added).
