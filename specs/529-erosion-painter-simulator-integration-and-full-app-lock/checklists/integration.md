# Requirements Quality Checklist: R02-G23-09 simulator integration and full app lock

**Purpose**: Unit tests for the requirements of feature 529 (identifiers, interface journeys, schema examples,
release configuration, candidate availability, prerequisites, evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 519's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Identifiers

- [x] CHK001 Is every panel control the tests use named with its exact identifier and the shared prefix, and is the
  full list pinned and checked unique and used once (the tool buttons' names and the two exclusive `failure`
  uses stated)? [Completeness, Spec §FR-R02G2309-001; Clarifications Q1]
- [x] CHK002 Is it stated whether any panel text is exempt from carrying an identifier (none is; the level and actions
  line is `actions`), so FR-001's scope is exact? [Clarity, Spec §Clarifications Q1]
- [x] CHK003 Is it stated that the list is the one features 523 … 527 built, extended only if this feature adds a
  control? [Consistency, Spec §Clarifications Q1]

## Interface journeys

- [x] CHK004 Is the end-to-end journey stated step by step (open, dismiss the tutorial, Direction + to east, Seed
  counted by the actions left, Run) with the texts the tests read? [Clarity, Spec §Clarifications Q2]
- [x] CHK005 Is the save point before a relaunch addressed (background before terminate)? [Edge Case, Spec §Edge Cases]
- [x] CHK006 Is each interface test bounded in time (under 90 s plus setup, inside the 180 s allowance) and placed in a
  named serial chunk whose key is unique? [Clarity, Spec §Clarifications Q2; Plan §Technical Context]

## Schema examples

- [x] CHK007 Are both earlier schemas (1 and 2) covered with their exact contents (the schema-1 action named: a raise of
  the editable cell (4, 1); the certified count of 1 without the run) and the expected restore into schema 3?
  [Completeness, Spec §Clarifications Q3]
- [x] CHK008 Is the registration comment's correction stated? [Consistency, Spec §Clarifications Q3]

## Release and availability

- [x] CHK009 Is release exclusion of test-only code stated with the symbols and the checks that prove it? [Completeness,
  Spec §Clarifications Q4]
- [x] CHK010 Are both sides of candidate availability defined (unavailable without the testing argument, openable with
  it)? [Coverage, Spec §Clarifications Q5]
- [x] CHK011 Is all-level solvability tied to a named regression with a measurable result (100 of 100)?
  [Measurability, Spec §SC-R02G2309-004]

## Prerequisites and evidence

- [x] CHK012 Is the prerequisite state current (R02-G23-04 … 07 recorded, 08 recorded before implementation)?
  [Consistency, Spec §Canonical overrides]
- [x] CHK013 Are both build configurations and the reference regression named as required evidence? [Completeness,
  Spec §SC-R02G2309-003, 005]
- [x] CHK014 Are device-only journeys separated as {device} with their later feature (520)? [Scope, Spec
  §SC-R02G2309-006]
- [x] CHK015 Is it stated that this feature adds no visuals and no new layout (identifiers, tests and examples only), so
  code-only graphics, iPad/iPhone layout and licensing are unchanged? [Consistency, Spec §Assumptions]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK002 and CHK011 failed at first reading and were corrected in the spec: it was not stated whether any panel text
  is exempt from an identifier (none is), and clarification Q4's impact did not name SC-R02G2309-004 (the 100-of-100
  regression).
