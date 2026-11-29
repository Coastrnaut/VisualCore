# Implementation Plan: R02-G23-10 — Erosion Painter: device automation preparation

**Branch**: `530-erosion-painter-device-automation-preparation` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Write Erosion Painter's device contract without touching a device: `docs/apps/erosion-painter/device-rows.json` (schema
1 of feature 310: the device scenario set of 12 scenarios, the devices D1, D2, D3 tied to the ledger's DEV1/2/3-R02-G23
rows, and rows ERO-D1 … ERO-D8 with procedure, measurements, pass condition, gating, covered tasks, owner steps and
status "pending device campaign") and the written plan `docs/apps/erosion-painter/device-campaign.md` modelled on
Mycelium Architect's (`docs/apps/mycelium-architect/device-campaign.md`). The existing generic
`scripts/check_device_rows.py` validates it, unchanged, against the scenario manifest, the ledger and the open {device}
tasks of features 521–529 (its round-two numbering gives R02-G23 the range 521 … 529; no `EXTRA_ITEMS` entry is needed);
`scripts/test_scripts.py` gains `ErosionPainterDeviceRowsCheckTests` on the real definition and `release_check.py` a
step `device-rows-r02-g23`. Research: [research.md](research.md). Data: [data-model.md](data-model.md). Contract:
[contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Python 3 (standard library) for the check and its tests; JSON and Markdown for the contract.
**Primary dependencies**: `Packages/ExperiencesRound02/ErosionPainter/scenario-manifest.json` (94 scenarios),
`.autonomy/migration/ledger.json` (read only), `specs/52[1-9]-erosion-painter-*/tasks.md`,
`docs/performance/budgets.md`, feature 310's check. **Testing**: `python3 scripts/test_scripts.py` (alone);
`python3 scripts/check_device_rows.py --experience r02-g23.erosion-painter`. **Constraints**: no device contact, no
device number, no Swift change, no change to the ledger, no change to the check's rules.

**Prerequisites**: R02-G23-05 … R02-G23-08 (features 525–528) are recorded in the ledger and R02-G23-09 (feature 529) is
recorded before this feature's implementation; the coverage is read from their final task lists (T-R02G2303-012,
T-R02G2304-012, T-R02G2306-011, T-R02G2307-012, T-R02G2308-012, T-R02G2309-011).

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| V Implementation Before Devices | PASS — nothing contacts a device; every row is pending; D3 stays on iPadOS 26.5. |
| VI Evidence Over Assertion | PASS — no device value is claimed; the check refuses a result field. |
| VIII Public Apple APIs, Privacy and Truthful Capabilities | PASS — the definition names no device identifier. |
| XI One App and Stable Experience Identity | PASS — the experience id and the ledger rows are matched exactly. |

Post-design re-check: PASS — the design adds two documents, one release step and one test class; no device is
contacted, installed or listed before ImplementationLock-100, and the DEV rows stay pending.

## Project Structure

```text
docs/apps/erosion-painter/device-rows.json            new   definition (lead)
docs/apps/erosion-painter/device-campaign.md          new   written plan (agent B, from the definition)
scripts/test_scripts.py                              edit  ErosionPainterDeviceRowsCheckTests (agent A, own file)
scripts/release_check.py                             edit  step device-rows-r02-g23 (lead)
docs/automatedtesting.md                             edit  device-rows entry (lead)
Packages/ExperiencesRound02/README.md                edit  device preparation line (lead)
docs/architecture/erosion-painter.md                  edit  device preparation section (lead)
README.md                                            edit  feature count and date at the record (lead)
```

**Dependency graph**: R02-G23-09 recorded → baselines → definition and release step (lead) → {tests (agent A), written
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
the script tests (alone, no run-check meanwhile), retests both results and records.
