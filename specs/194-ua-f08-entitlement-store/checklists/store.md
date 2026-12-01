# Requirements Quality Checklist: UA-F08 premium entitlement and the single purchase

**Purpose**: Unit tests for the requirements of feature 194 (product, entitlement, gates, purchase states, ownership,
no unlock flag, paywall, fixtures, release scan)
**Created**: 2026-12-01
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-12-01, following feature 198's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Completeness

- [x] CHK001 Is every acceptance item of the brief (1)–(8) mapped to at least one functional requirement and one success
  criterion? [Traceability, Spec §FR-U08-001 … 021; SC-U08-001 … 008]
- [x] CHK002 Are all nine entitlement states named with what each unlocks? [Completeness, Spec §FR-U08-003;
  data-model.md]
- [x] CHK003 Are both gates and every path that could open a premium experience (tile, restored route, argument,
  scenario run) covered? [Coverage, Spec §Clarifications Q1; FR-U08-006, 007]
- [x] CHK004 Is every absorbed source requirement listed as adopted, adapted or superseded with a reason?
  [Traceability, Spec §Absorbed source requirements]

## Clarity

- [x] CHK005 Is "verified" defined (what counts as an unlocking transaction, ownership kinds, revocation)?
  [Clarity, Spec §Clarifications Q3]
- [x] CHK006 Is what decides that an experience is premium stated (catalog tier, not code)? [Clarity, Spec
  §Clarifications Q1]
- [x] CHK007 Is the paywall's required copy and its forbidden patterns stated concretely? [Clarity, Spec §FR-U08-017]

## Consistency

- [x] CHK008 Do the product rules agree with ADR-0009 D-03/D-04 and Auto-Creator.md section 14 (one non-consumable,
  USD 1.99, no stored flag, restore on a button)? [Consistency, Spec §FR-U08-001, 005, 010]
- [x] CHK009 Do the fixture names and their build conditions agree across the spec, plan and contract? [Consistency,
  Spec §Clarifications Q4; contracts/store-api.md]

## Measurability

- [x] CHK010 Are the configuration test's failing cases enumerated (second product, subscription, consumable, synced
  id)? [Measurability, Spec §SC-U08-001]
- [x] CHK011 Is "the launcher never waits for the store" made checkable? [Measurability, Spec §SC-U08-007]

## Lifecycle and failure coverage

- [x] CHK012 Are interruption, refunds while open, repeated taps, concurrent updates and store unavailability given
  defined outcomes? [Coverage, Spec §Edge Cases]
- [x] CHK013 Is the controller's start, ownership and cancellation specified? [Lifecycle, Spec §Clarifications Q2]

## Privacy, no advertising, accessibility, devices

- [x] CHK014 Does the spec forbid stored unlock flags and name the one framework-owned defaults key that is allowed?
  [Privacy, Spec §FR-U08-005]
- [x] CHK015 Are an accessible presentation for every state and the absence of advertising, tracking and networking
  required? [Accessibility, Spec §FR-U08-009, 020]
- [x] CHK016 Is the simulator/device split explicit: purchase sheet, Ask to Buy and restore with a sandbox account are
  `{device}`; App Store Connect items are owner-only? [Scope, Spec §FR-U08-019]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- Fourteen items passed on the clarified spec; two failed first and were corrected in the spec: CHK012 (repeated taps
  on Buy had no defined outcome; an edge case added) and CHK014 (the inventory would have flagged StoreKit's own
  `SKTransactionUpdatesLastChecked`; FR-U08-005 now names the allowance).
