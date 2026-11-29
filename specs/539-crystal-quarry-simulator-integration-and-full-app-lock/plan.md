# Implementation Plan: R02-G24-09 — Crystal Quarry: simulator integration and full app lock

**Branch**: `539-crystal-quarry-simulator-integration-and-full-app-lock` (spec directory only; work on `main`)
| **Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Prove Crystal Quarry inside the one app on the simulator while it stays a candidate, on feature 529's pattern. In the
host-tested `CrystalQuarryCore`: `CrystalQuarryExperienceCore.schemaOneExample()` and `schemaTwoExample()` (stored
migration examples, the envelope of `ErosionPainterSchemaExamples`, seed 3_539). In the experience: the 51 names
`CrystalQuarryControls.identifierNames` pins once feature 537 is built (47 of features 533 … 536 plus `replay`,
`replay-step`, `replay-stop`, `replay-position`) gain a test that each carries the prefix and is used once in the panel
source (`failure` on two exclusive branches). In the app: the registration stores both examples (its comment "Snapshot
schema 1, so no earlier example is stored yet" corrected); app unit tests restore them, pin level 1's certified plan
(`split (2, 0)`, `lift (2, 0)`, then the commit, on the first plane) against the Core, open the candidate through the
registry and engine and confirm it is not available; interface tests `CQPlayUITests` and `CQReplayUITests` (namespace
`CQ`) in a new serial chunk `g4`; the Release simulator build and symbol check run as evidence (`CrystalQuarryGolden`
is forbidden since feature 538, `acceptanceScenarios` already). Feature 538's regression is re-run for all-level
solvability. Research: [research.md](research.md). Data: [data-model.md](data-model.md). Contract:
[contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

**Prerequisites recorded first**: R02-G24-01 … R02-G24-05 (features 531 … 535) recorded pass on 2026-11-29,
R02-G24-06 (feature 536) and R02-G24-07 (feature 537) recorded, and R02-G24-08 (feature 538) recorded before this
feature's implementation starts; the stars, level picker, tutorial dismissal and schema 2 (535), the announcements and
Sound (536), the replay, traces and schema 3 (537) and `CrystalQuarryGolden` with
`scripts/crystal_quarry_regression.py` (538) are in code.

## Technical Context

**Language/Version**: Swift 6, XCTest (interface tests and app unit tests), swift-testing (package tests), Python 3
(release checks).
**Primary dependencies**: CrystalQuarryCore and CrystalQuarryExperience; VisualCoreExperience
(`MigrationExample`, `ExperienceSnapshot`, `DigestBuilder`); the app's registry, `DebugLaunch` and UI test support.
**Testing**: host `swift test --package-path Packages/ExperiencesRound02`; `xcodebuild_package.py --only-testing
CrystalQuarryExperienceTests` on `sim-27.2`; `release_check.py --only app-build-for-testing-ios27 app-unit-ios27
app-ui-ios27-g4 app-release-build app-release-symbols`; the 538 regression.
**Constraints**: no new target; Crystal Quarry stays in `candidates`; no device; `xcodegen generate` after the new
UI test folder (memory xcodegen-after-new-app-files); the chunk key `g4` grepped free in `scripts/release_check.py`
(2026-11-29: `UI_CHUNKS` ends at `f4`, `g2` and `g3` are Generative Art Studio's, no `"g4"` anywhere; memory
ui-chunk-keys-unique); no UI class or folder uses `CQ`.
**Counted bounds**: 3 interface tests (2 play, 1 replay), each under 90 s plus about 30 s of automation-session setup
per launch (the relaunch test: 90 + 2 × 30 = 150 s, inside the 180 s per-test allowance); a press retried at most 3
times and counted only when its value or the actions-left count moves; exactly 2 Column + presses and no Row press to
reach (2, 0) from the cursor's start (0, 0), no Plane or Rotate press (the split uses the first plane); the replay of
level 1's three-step trace (split, lift, commit) stepped at most 5 times; 2 stored examples; 4 app unit tests; host
example tests under 10 s each; `identifierNames` 51 names.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| II App-Neutral Public API | PASS — the examples live in the game's Core; the app only registers them. |
| IV Host-Testable Domain Logic, Test-First | PASS — the examples are host-tested before the app uses them. |
| V Implementation Before Devices | PASS — no device; D1–D3 journeys wait (feature 540). |
| VI Evidence Over Assertion | PASS — interface, unit, release, symbol and regression runs are recorded checks. |
| VII Native, Accessible UI | PASS — identifiers sit beside the existing labels and values; the list is pinned. |
| XI One App and Stable Experience Identity | PASS — one target; `r02-g24.crystal-quarry` unchanged; 1 → 3, 2 → 3. |
| XII One Purchase and No Advertising | PASS — free; nothing sold. |
| XIII Code-Driven Visuals | PASS — no visual change; the shaders of features 533 and 536 are untouched. |

Post-design re-check: PASS (the contract adds only Core examples and a test of the name list; no renderer, target or
sale).

## Project Structure

```text
Packages/ExperiencesRound02/CrystalQuarry/Core/CrystalQuarrySchemaExamples.swift            new  examples (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarrySchemaExampleTests.swift   new  restore (lead)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryIdentifierTests.swift  new (lead)
Apps/VisualCore/App/ExperienceRegistry.swift                          edit  examples, comment (lead)
Apps/VisualCore/Tests/Unit/AppModelTests.swift                        edit  examples, level 1 pins, candidate (agent B)
Apps/VisualCore/Tests/UI/CrystalQuarry/CQSupport.swift              new   (agent C)
Apps/VisualCore/Tests/UI/CrystalQuarry/CQPlayUITests.swift          new   (agent C)
Apps/VisualCore/Tests/UI/CrystalQuarry/CQReplayUITests.swift        new   (agent C)
scripts/release_check.py, scripts/test_scripts.py                     edit  chunk g4 serial (lead)
project.yml + xcodegen                                                regenerate for the new UI test folder (lead)
docs/architecture/crystal-quarry.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md (lead)
```

**Dependency graph**: R02-G24-08 recorded → baselines → examples, identifier test and registration (lead) → {app unit
tests (B), interface tests (C), chunk `g4` and xcodegen (lead)} → release build and symbols, regression → docs,
round-two host chunks, script tests, rendering and reference runs → converge, seal, record.

**Migration**: none of the format; the examples prove 1 → 3 and 2 → 3 through features 535 and 537's steps.
**Rollback**: revert the commits; the registration without `examples:` and chunk `g4` removed restore today's state.
**CI**: `CrystalQuarry` is already in round-two host half b's filter (`.github/workflows/ci.yml`); the new example
and identifier tests join it; the interface chunk runs locally as gate evidence only, as `f4` does; check the record
push's run with `gh run list`.

## Parallel work

The lead writes the examples, the identifier test, the registration, chunk `g4` (with `test_crystal_quarry_ui_chunk`)
and xcodegen first (shared files); then agent B (app unit tests) and agent C (interface tests) work on their separate
files in isolated copies; the lead builds, runs, retests every agent result and records.
