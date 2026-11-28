# Tasks: R02-G22-10 — Mycelium Architect: device automation preparation

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md). Gate R02-G22-10 (migration ledger). Evidence:
`python3 scripts/migration_ledger.py run-check --gate R02-G22-10 --name <check> -- <command>` (never a scratchpad path;
recorded only after every agent has reported). Commit after every task with its check record (no trailers). No device
is contacted. No {owner} tasks; one {device} task. Prerequisites: R02-G22-05 … R02-G22-09 recorded.

## Phase 1: Setup

- [X] T-R02G2210-001 Baselines after R02-G22-09 is recorded: `--name baseline-host`, `--name baseline-timing`, `--name — Verified 2026-11-28: 2026-11-28: baseline-host, baseline-timing, baseline-round02-1/2/3c/3e/3f exit=0
  baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f` (the five round-two chunks, 1 with `MyceliumArchitect`; no Swift changes
  follow; the rendering baseline is R02-G22-09's runs)

## Phase 2: Story 1 — the campaign knows what to run (P1) 🎯

- [X] T-R02G2210-002 [US1] Create `docs/apps/mycelium-architect/device-rows.json` (data-model.md: "schema 1, sorted keys"; — Verified 2026-11-28: 2026-11-28: device-rows.json (8 rows MYC-D1 … MYC-D8, 12 scenarios) and release step device-rows-r02-g22 installed; device-rows exit=0 (PASS (8 rows, 12 scenarios))
  devices D1 → DEV1-R02-G22, D2 → DEV2-R02-G22, D3 → DEV3-R02-G22; the 12 scenarios of clarification Q2; rows MYC-D1 …
  MYC-D8 of clarification Q1 with title, devices, procedure, measurements, pass (clarification Q5), gating (false only
  for MYC-D6), covers, owner_steps, status "pending device campaign"; no result field; MYC-D8 reads the panel's win text,
  MYC-D5 quotes feature 516's spoken win announcement); edit `scripts/release_check.py` (step
  `device-rows-r02-g22`); `--name device-rows -- python3 scripts/check_device_rows.py --experience
  r02-g22.mycelium-architect` (expected `device-rows r02-g22.mycelium-architect: PASS (8 rows, 12 scenarios)`)
- [X] T-R02G2210-003 [P] [US1] Write `MyceliumArchitectDeviceRowsCheckTests` (agent A, as a separate file the lead inserts — Verified 2026-11-28: 2026-11-28: MyceliumArchitectDeviceRowsCheckTests (8 tests: real definition passes, five named defects fail, release step) inserted into test_scripts.py by the lead; script-tests exit=0 (run alone)
  into `scripts/test_scripts.py` above the `if __name__ == "__main__":` block: the real Mycelium Architect definition passes;
  a copy with a scenario removed, a copy with MYC-D1's `pass` field removed, a copy naming an unknown scenario, a copy
  with T-R02G2209-011 and a copy with T-R02G2204-012 dropped from every row's covers each fail by name with the five
  reasons of contracts/api.md; the release step `device-rows-r02-g22` runs the
  check for `r02-g22.mycelium-architect`); `--name script-tests` (alone)

## Phase 3: Story 2 — a person can follow the plan (P2)

- [X] T-R02G2210-004 [P] [US2] Create `docs/apps/mycelium-architect/device-campaign.md` (agent B, modelled on — Verified 2026-11-28: 2026-11-28: device-campaign.md installed (agent B draft; MYC-D4 pass extended by the lead in both files); lead review by script: ids MYC-D1 … MYC-D8, titles, devices D1/D2/D3, gating (MYC-D6 non-gating) and status equal the definition; docs exit=0
  `docs/apps/binary-gardens/device-campaign.md`, read against the gestures of feature 514: devices and order, D3 on
  iPadOS 26.5 never updated, owner actions as BLOCKED_OWNER_ACTION, every row MYC-D1 … MYC-D8 with devices, procedure,
  pass condition and "pending device campaign", no number claimed, the stress session only in the device campaign);
  the lead reviews that its ids, titles, devices and gating equal the definition's and records the review in the tick
  (User Story 2, scenario 2); `--name docs -- python3 scripts/validate_docs.py`

## Phase 4: Regression, documentation and close

- [X] T-R02G2210-005 Docs: `docs/architecture/mycelium-architect.md` (device preparation), — Verified 2026-11-28: 2026-11-28: docs (architecture device preparation, package README, automatedtesting); validate_docs PASS; round02-host-1/2/3c/3e/3f exit=0
  `Packages/ExperiencesRound02/README.md`, `docs/automatedtesting.md`; `--name round02-host-1`, `-2`, `-3c`, `-3e`,
  `-3f`
- [X] T-R02G2210-006 No Stage One breakage: `--name rendering-27`, `--name rendering-26`, `--name experiences`, `--name — Verified 2026-11-28: 2026-11-28: rendering-27, rendering-26, experiences, host-full exit=0
  host-full` (nothing in the app changes)
- [X] T-R02G2210-007 Reference regression chunk 1 (`--name reference-1`) — Verified 2026-11-28: 2026-11-28: reference-1 exit=0
- [X] T-R02G2210-008 Reference regression chunk 2 (`--name reference-2`) — Verified 2026-11-28: 2026-11-28: reference-2 exit=0
- [ ] T-R02G2210-009 {device} After ImplementationLock-100: the device campaign (UA-F13) runs rows MYC-D1 … MYC-D8 on D1,
  D2, D3 (SC-R02G2210-004)
- [X] T-R02G2210-010 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record; — Verified 2026-11-28: 2026-11-28: converge round 1 converged (nothing appended); README row and gate list updated
  README row and gate list updated; after the record push, check its CI run with `gh run list`

## Dependencies and parallel work

001 → 002 (lead) → {003 (agent A), 004 (agent B)} → 005 … 008, 010. 009 stays open until device testing. Shared files
(definition, release_check.py, script tests, docs) stay with the lead except the two agent files. MVP: Story 1.
Requirement coverage: FR-001 → 002; FR-002 → 004; FR-003 → 002, 003; FR-004 → 002, 003; FR-005 → 005 … 008; FR-006 →
002, 003.
