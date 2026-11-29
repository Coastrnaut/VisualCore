# Tasks: R02-G23-10 — Erosion Painter: device automation preparation

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G23-10 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G23-10 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). No device
is contacted. No {owner} tasks; one {device} task. Prerequisites: R02-G23-05 … R02-G23-09 recorded.

## Phase 1: Setup

- [X] T-R02G2310-001 Baselines after R02-G23-09 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-29: run-checks R02-G23-10/baseline-host, baseline-timing, baseline-round02-1, -2, -3c, -3e, -3f all exit=0 after R02-G23-09's record
  baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two chunks, 1 with `ErosionPainter`; no Swift changes
  follow; the rendering baseline is R02-G23-09's runs)

## Phase 2: Story 1 — the campaign knows what to run (P1) 🎯

- [X] T-R02G2310-002 [US1] Create `docs/apps/erosion-painter/device-rows.json` (data-model.md: "schema 1, sorted keys"; — Verified 2026-11-29: run-check R02-G23-10/device-rows exit=0: device-rows r02-g23.erosion-painter: PASS (8 rows, 12 scenarios); release step device-rows-r02-g23 added
  devices D1 → DEV1-R02-G23, D2 → DEV2-R02-G23, D3 → DEV3-R02-G23; the 12 scenarios of clarification Q2; rows ERO-D1 …
  ERO-D8 of clarification Q1 with title, devices, procedure, measurements, pass (clarification Q5), gating (false only
  for ERO-D6), covers, owner_steps, status "pending device campaign"; no result field; ERO-D8 reads the panel's win
  text, ERO-D5 quotes feature 526's spoken win announcement); edit `scripts/release_check.py` (step
  `device-rows-r02-g23`); `--name device-rows -- python3 scripts/check_device_rows.py --experience
  r02-g23.erosion-painter` (expected `device-rows r02-g23.erosion-painter: PASS (8 rows, 12 scenarios)`)
- [X] T-R02G2310-003 [P] [US1] Write `ErosionPainterDeviceRowsCheckTests` (agent A, as a separate file the lead inserts — Verified 2026-11-29: run-check R02-G23-10/script-tests exit=0 (853 tests, run alone; ErosionPainterDeviceRowsCheckTests 8: real definition passes, five named failures, release step runs the check)
  into `scripts/test_scripts.py` above the `if __name__ == "__main__":` block: the real Erosion Painter definition
  passes; a copy with a scenario removed, a copy with ERO-D1's `pass` field removed, a copy naming an unknown scenario,
  a copy with T-R02G2309-011 and a copy with T-R02G2304-012 dropped from every row's covers each fail by name with the
  five reasons of contracts/api.md; the release step `device-rows-r02-g23` runs the check for
  `r02-g23.erosion-painter`); `--name script-tests` (alone)

## Phase 3: Story 2 — a person can follow the plan (P2)

- [X] T-R02G2310-004 [P] [US2] Create `docs/apps/erosion-painter/device-campaign.md` (agent B, modelled on — Verified 2026-11-29: run-check R02-G23-10/docs exit=0; lead review 2026-11-29: the plan's ERO-D1 … ERO-D8 ids, titles, devices (D1, D2, D3) and gating (all yes, ERO-D6 no) equal the definition's; quoted refusal and announcement wording found in ErosionPainterPlay.swift and ErosionPainterFeedbackPlan.swift
  `docs/apps/mycelium-architect/device-campaign.md`, read against the gestures of feature 524: devices and order, D3 on
  iPadOS 26.5 never updated, owner actions as BLOCKED_OWNER_ACTION, every row ERO-D1 … ERO-D8 with devices, procedure,
  pass condition and "pending device campaign", no number claimed, the stress session only in the device campaign);
  the lead reviews that its ids, titles, devices and gating equal the definition's and records the review in the tick
  (User Story 2, scenario 2); `--name docs -- python3 scripts/validate_docs.py`

## Phase 4: Regression, documentation and close

- [X] T-R02G2310-005 Docs: `docs/architecture/erosion-painter.md` (device preparation), — Verified 2026-11-29: docs updated (architecture device preparation, package README, automatedtesting.md); run-checks round02-host-1, -2, -3c, -3e, -3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2310-006 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-29: run-checks R02-G23-10/rendering-27, rendering-26, experiences, host-full all exit=0
  host-full` (nothing in the app changes)
- [X] T-R02G2310-007 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-29: run-check R02-G23-10/reference-1 exit=0
- [X] T-R02G2310-008 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-29: run-check R02-G23-10/reference-2 exit=0 (4 of 4)
- [ ] T-R02G2310-009 {device} After ImplementationLock-100: the device campaign (UA-F13) runs rows ERO-D1 … ERO-D8 on
  D1, D2, D3 (SC-R02G2310-004)
- [X] T-R02G2310-010 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-29: /speckit-converge 2026-11-29: converged, nothing appended (T-009 device task open until ImplementationLock-100); README row and gate list updated; seal and record follow; the record push's CI run is checked with gh run list
  README row and gate list updated; after the record push, check its CI run with `gh run list`

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 … 008, 010. 009 stays open until device testing. Shared files
(definition, release_check.py, script tests, docs) stay with the lead except the two agent files. MVP: Story 1.
Requirement coverage: FR-001 → 002; FR-002 → 004; FR-003 → 002, 003; FR-004 → 002, 003; FR-005 → 005 … 008; FR-006 →
002, 003.
