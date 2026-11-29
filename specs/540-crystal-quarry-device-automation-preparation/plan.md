# Implementation Plan: R02-G24-10 — Crystal Quarry: device automation preparation

**Branch**: `540-crystal-quarry-device-automation-preparation` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Write Crystal Quarry's device contract without touching a device: `docs/apps/crystal-quarry/device-rows.json` (schema
1 of feature 310: the device scenario set of 12 scenarios, the devices D1, D2, D3 tied to the ledger's DEV1/2/3-R02-G24
rows, and rows CQ-D1 … CQ-D8 with procedure, measurements, pass condition, gating, covered tasks, owner steps and
status "pending device campaign") and the written plan `docs/apps/crystal-quarry/device-campaign.md` modelled on
Erosion Painter's (`docs/apps/erosion-painter/device-campaign.md`, feature 530). The existing generic
`scripts/check_device_rows.py` validates it, unchanged, against the scenario manifest, the ledger and the open {device}
tasks of features 531–539 (its round-two numbering gives R02-G24 the range 531 … 539; no `EXTRA_ITEMS` entry is needed);
`scripts/test_scripts.py` gains `CrystalQuarryDeviceRowsCheckTests` on the real definition and `release_check.py` a
step `device-rows-r02-g24` after `device-rows-r02-g23`. Research: [research.md](research.md). Data:
[data-model.md](data-model.md). Contract: [contracts/api.md](contracts/api.md). Quickstart:
[quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Python 3 (standard library) for the check and its tests; JSON and Markdown for the contract.
**Primary dependencies**: `Packages/ExperiencesRound02/CrystalQuarry/scenario-manifest.json` (schema 1, experience
`r02-g24.crystal-quarry`, 19 controls, 94 scenarios), `.autonomy/migration/ledger.json` (read only),
`specs/53[1-9]-crystal-quarry-*/tasks.md`, `docs/performance/budgets.md`, feature 310's check. **Testing**:
`python3 scripts/test_scripts.py` (alone); `python3 scripts/check_device_rows.py --experience r02-g24.crystal-quarry`.
**Constraints**: no device contact, no device number, no Swift change, no change to the ledger, no change to the
check's rules.

**Prerequisites**: R02-G24-01 … R02-G24-06 (features 531–536) are recorded in the ledger; R02-G24-07 … R02-G24-09
(features 537–539) are pending at this writing (537 under implementation, 538 and 539 not yet implemented). This
feature's implementation starts only after R02-G24-09 (feature 539) is recorded, as feature 530 followed 529. The
coverage is read from the task lists of 531–539 as they stand when this gate is recorded; today the open {device}
tasks are T-R02G2403-012, T-R02G2404-012, T-R02G2406-011, T-R02G2407-012, T-R02G2408-012 and T-R02G2409-011, and a
{device} task that 537, 538 or 539 adds later fails the check until a row covers it. Rows that name a control or a
journey of a not-yet-recorded feature (Replay, Step, Stop of 537; the `CQ` journeys of 539) are written from its
specification and confirmed against the code before the record.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — no renderer, shader or GPU path change; rows measure the existing path. |
| II App-Neutral Public API | PASS — no public VisualCore symbol changes; no API baseline update. |
| II-a Preserve the Reference and Prove It | PASS — the seven-step reference regression runs in two chunks. |
| III Explicit GPU Lifecycle and Thread Ownership | PASS — no lifecycle code; suspend and re-entry are scenarios. |
| IV Host-Testable Domain Logic, Test-First | PASS — `CrystalQuarryDeviceRowsCheckTests` run on host. |
| V Implementation Before Devices | PASS — nothing contacts a device; every row is pending; D3 stays on iPadOS 26.5. |
| VI Evidence Over Assertion | PASS — no device value is claimed; the check refuses a result field. |
| VII Native, Accessible UI | PASS — CQ-D6 plans the VoiceOver walk-through (non-gating, P-08); no UI change. |
| VIII Public Apple APIs, Privacy and Truthful Capabilities | PASS — the definition names no device identifier. |
| IX Bounded Untrusted Input | PASS — the check reads repository files only and fails on a missing or bad one. |
| X Licensing and Provenance | PASS — no new visual, audio or third-party content; documents only. |
| XI One App and Stable Experience Identity | PASS — the experience id and the ledger rows are matched exactly. |
| XII One Purchase and No Advertising | PASS — no purchase, store or advertising change; the game stays free. |
| XIII Code-Driven Visuals | PASS — no visual assets; the graphics of features 533, 536 and 539 stay. |

Post-design re-check: PASS — the design adds two documents, one release step and one test class; no device is
contacted, installed or listed before ImplementationLock-100, and the DEV rows stay pending.

## Project Structure

```text
docs/apps/crystal-quarry/device-rows.json             new   definition (lead)
docs/apps/crystal-quarry/device-campaign.md           new   written plan (agent B, from the definition)
scripts/test_scripts.py                              edit  CrystalQuarryDeviceRowsCheckTests (agent A, own file)
scripts/release_check.py                             edit  step device-rows-r02-g24 (lead)
docs/automatedtesting.md                             edit  device-rows entry (lead)
Packages/ExperiencesRound02/README.md                edit  device preparation line (lead)
docs/architecture/crystal-quarry.md                   edit  device preparation section (lead)
README.md                                            edit  feature count and date at the record (lead)
```

**Dependency graph**: R02-G24-09 recorded → baselines → definition and release step (lead) → {tests (agent A), written
plan (agent B)} → check and script tests (lead, alone) → docs → Stage One and reference regression → converge → seal and
record.

**Owners**: the lead holds every shared file, every Spec Kit skill, the check, the runs and the commits; agent A the
test class, agent B the written plan. Every device handling step (unlock, trust, signing, settings, charging) is the
owner's, written in each row's `owner_steps` and recorded by the campaign as BLOCKED_OWNER_ACTION; none is done here.

**Migration**: none (no saved state, schema or ledger change). **Rollback**: revert the commits; nothing persists.

**CI**: `ci.yml`'s "Script tests" step runs the new class; no Swift job changes, so no round-two host chunk filter
changes. Pushes are batched so a CI run completes; a failure is fixed before the next gate.

## Parallel work

The lead writes the definition and the release step first; agent A writes the test class as a separate file that the
lead merges into `scripts/test_scripts.py`, and agent B writes the plan from the definition; the lead runs the check,
the script tests (alone, no run-check meanwhile), retests both results, reviews the plan's ids, titles, devices and
gating against the definition and records.
