# Tasks: R02-G25-10 — Starlight Surveyors: device automation preparation

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G25-10 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G25-10 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). No device
is contacted. No {owner} tasks; one {device} task. Prerequisites: R02-G25-05 … R02-G25-09 recorded.

## Phase 1: Setup

- [X] T-R02G2510-001 Baselines after R02-G25-09 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-30: Verified 2026-11-30: run-checks R02-G25-10/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 after R02-G25-09's record
  baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two chunks, 1 with `StarlightSurveyors`; no Swift
  changes follow; the rendering baseline is R02-G25-09's runs; implementation starts only after R02-G25-09 is recorded)

## Phase 2: Story 1 — the campaign knows what to run (P1) 🎯

- [X] T-R02G2510-002 [US1] Create `docs/apps/starlight-surveyors/device-rows.json` (data-model.md: "schema 1, sorted — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-10/device-rows exit=0: device-rows r02-g25.starlight-surveyors: PASS (9 rows, 12 scenarios); release step device-rows-r02-g25 added; texts confirmed against StarlightSurveyorsFeedbackPlan.swift, StarlightSurveyorsControls.swift, StarlightSurveyorsGestureController.swift
  keys"; devices D1 → DEV1-R02-G25, D2 → DEV2-R02-G25, D3 → DEV3-R02-G25; the 12 scenarios of clarification Q2; rows
  STS-D1 … STS-D9 of clarification Q1 with title, devices, procedure, measurements, pass (clarification Q5), gating
  (false only for STS-D6), covers, owner_steps, status "pending device campaign"; no result field (`result`,
  `results`, `value`, `measured`, `measurement_values`); STS-D8 reads the panel's "Won", "Best: 3 of 3 stars" and
  "Step 5 of 5", STS-D5 quotes feature 546's spoken win announcement, STS-D9 covers T-R02G2505-011 (research R6));
  confirm every control and text a row names against the code of 544 … 549 as installed; edit
  `scripts/release_check.py` (step `device-rows-r02-g25` after `device-rows-r02-g24`); `--name device-rows -- python3
  scripts/check_device_rows.py --experience r02-g25.starlight-surveyors` (expected `device-rows
  r02-g25.starlight-surveyors: PASS (9 rows, 12 scenarios)`)
- [X] T-R02G2510-003 [P] [US1] Write `StarlightSurveyorsDeviceRowsCheckTests` (agent A, as a separate file the lead — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-10/script-tests exit=0 (884 tests, run alone; StarlightSurveyorsDeviceRowsCheckTests 9: real definition passes, five named failures, a result field fails, release step runs the check)
  inserts into `scripts/test_scripts.py` above the `if __name__ == "__main__":` block: the real Starlight Surveyors
  definition passes; a copy with a scenario removed, a copy with STS-D1's `pass` field removed, a copy naming an
  unknown scenario, a copy with T-R02G2509-013 and a copy with T-R02G2505-011 dropped from every row's covers each
  fail by name with the five reasons of contracts/api.md; a row with a `result` field fails; the release step
  `device-rows-r02-g25` runs the check for `r02-g25.starlight-surveyors`); `--name script-tests` (alone)

## Phase 3: Story 2 — a person can follow the plan (P2)

- [X] T-R02G2510-004 [P] [US2] Create `docs/apps/starlight-surveyors/device-campaign.md` (agent B, modelled on — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-10/docs exit=0; lead review 2026-11-30: the plan's STS-D1 … STS-D9 ids, titles, devices (D1, D2, D3) and gating (all yes, STS-D6 no) equal the definition's, compared by script; level 1's certified plan in STS-D8 matches feature 549's pins; quoted texts found in StarlightSurveyorsFeedbackPlan.swift, StarlightSurveyorsControls.swift, StarlightSurveyorsGestureController.swift
  `docs/apps/crystal-quarry/device-campaign.md`, read against the gestures of feature 544 and the panel of 545 … 549:
  devices and order, D3 on iPadOS 26.5 never updated, owner actions as BLOCKED_OWNER_ACTION, every row STS-D1 …
  STS-D9 with devices, owner steps, procedure, measurements, expected outcome, pass condition and "pending device
  campaign", level 1's certified plan in STS-D8 (Turn X +, Turn Z -, Zoom -, Lock, Commit; actions left 9 → 8 → 7 →
  6), no number claimed, the stress session only in the device campaign); the lead reviews that its ids, titles,
  devices and gating equal the definition's and records the review in the tick (User Story 2, scenario 2;
  SC-R02G2510-005); `--name docs -- python3 scripts/validate_docs.py`

## Phase 4: Regression, documentation and close

- [X] T-R02G2510-005 Docs: `docs/architecture/starlight-surveyors.md` (device preparation), — Verified 2026-11-30: Verified 2026-11-30: docs updated (architecture device preparation, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2510-006 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-30: Verified 2026-11-30: run-checks R02-G25-10/rendering-27, rendering-26, experiences, host-full all exit=0 (nothing in the app changes)
  host-full` (nothing in the app changes)
- [X] T-R02G2510-007 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-10/reference-1 exit=0
- [X] T-R02G2510-008 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-30: Verified 2026-11-30: run-check R02-G25-10/reference-2 exit=0
- [ ] T-R02G2510-009 {device} After ImplementationLock-100: the device campaign (UA-F13) runs rows STS-D1 … STS-D9 on
  D1, D2, D3 (SC-R02G2510-004)
- [X] T-R02G2510-010 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-30: Verified 2026-11-30: /speckit-converge 2026-11-30: converged, nothing appended (T-009 device task open until ImplementationLock-100); README row, gate list and count 249 → 250 updated; seal and record follow; the record push's CI run is checked with gh run list
  README row and gate list updated; after the record push, check its CI run with `gh run list`

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 … 008, 010. 009 stays open until device testing. Shared files
(definition, release_check.py, script tests, docs) stay with the lead except the two agent files. MVP: Story 1.
Requirement coverage: FR-001 → 002; FR-002 → 004; FR-003 → 002, 003; FR-004 → 002, 003; FR-005 → 005 … 008; FR-006 →
002, 003; FR-007 → 002, 004.
