# Requirements Quality Checklist: R02-G23-04 gameplay spatial interaction

**Purpose**: Unit tests for the requirements of feature 524 (picking, taps and tools, previews, cloud drag, epoch scrub,
orbit, constants, panel parity, presentation state, accessibility)
**Created**: 2026-11-28
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-28, following feature 514's checklist; every item
but CHK008 passed at first reading; it was fixed in the spec the same day.

## Picking

- [x] CHK001 Is the pick priority (reverse painter's order) and each target's hit rule stated? [Clarity, Spec
  §Clarifications Q1]
- [x] CHK002 Is the cell hit rule (the projected top at the shown height, cells in reverse drawing order) stated so that
  a tall mesa hides the cell behind it? [Measurability, Spec §Clarifications Q1]
- [x] CHK003 Is unusable input (non-finite point or size) defined as empty space? [Edge Case, Spec §Clarifications Q1]

## Taps and previews

- [x] CHK004 Are the outcomes of a tap with each of the four tools, on a placed cloud, on a fixed cloud, on another cell
  and on the gauge each defined? [Completeness, Spec §Clarifications Q2]
- [x] CHK005 Is the preview defined as the kernel's own change rule and erosion, never a second implementation?
  [Consistency, Spec §FR-R02G2304-006; Clarifications Q3]
- [x] CHK006 Are the release rules that send or cancel a preview stated? [Clarity, Spec §Clarifications Q3]

## Cloud drag and scrub

- [x] CHK007 Are the cloud drag's target rule, its two-action budget and its release outcomes (accepted cell, off the
  board, source, refused cell) defined? [Clarity, Spec §Clarifications Q4]
- [x] CHK008 Is the outcome of a drag from a fixed cloud stated with its reason in words? [Consistency, Spec
  §Clarifications Q4; contracts/api.md `fixedCloudReason`] (fixed 2026-11-28: sends nothing and says "This cloud is
  fixed by the level")
- [x] CHK009 Is the scrub formula and its availability in every stage stated? [Clarity, Spec §Clarifications Q2, Q4]

## Orbit, constants and panel

- [x] CHK010 Are the orbit rates, bounds and margin stated for every aspect 0.4 … 2.5 (iPhone and iPad layouts)?
  [Measurability, Spec §Clarifications Q5]
- [x] CHK011 Are the gesture constants named and required equal to feature 514's? [Consistency, Spec §FR-R02G2304-010]
- [x] CHK012 Are the panel additions listed and panel parity with every certified witness required? [Completeness,
  Spec §FR-R02G2304-011]
- [x] CHK013 Is the tool choice required to use buttons rather than a segmented picker? [Clarity, Spec §Clarifications
  Q2]

## Presentation state and accessibility

- [x] CHK014 Is it stated which state is presentation only and when it resets? [Completeness, Spec §FR-R02G2304-014]
- [x] CHK015 Are the non-colour cues for ghosts, refusals and inspection defined? [Coverage, Spec §FR-R02G2304-013]
- [x] CHK016 Are the reasons given in words for gestures outside playing defined verbatim? [Clarity, Spec
  §Clarifications Q2]

## Scope

- [x] CHK017 Is touch feel recorded as a `{device}` item, are simulator proofs and excluded items listed, and is
  originality stated? [Completeness, Spec §Canonical overrides; §SC-R02G2304-008; Excluded scope]

## Notes

- `/speckit-implement` reads these markers and does not change them.
