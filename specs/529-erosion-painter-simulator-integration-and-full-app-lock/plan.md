# Implementation Plan: R02-G23-09 — Erosion Painter: simulator integration and full app lock

**Branch**: `529-erosion-painter-simulator-integration-and-full-app-lock` (spec directory only; work on `main`)
| **Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Prove Erosion Painter inside the one app on the simulator while it stays a candidate, on feature 519's pattern. In the
host-tested `ErosionPainterCore`: `ErosionPainterExperienceCore.schemaOneExample()` and `schemaTwoExample()` (stored
migration examples, the envelope of `MyceliumArchitectSchemaExamples`, seed 2_529). In the experience: the 55 names
`ErosionPainterControls.identifierNames` already pins (features 523 … 527) gain a test that each carries the prefix and
is used once in the panel source (`failure` on two exclusive branches). In the app: the registration stores both
examples (its comment "Snapshot schema 1, so no earlier example is stored yet" corrected); app unit tests restore them,
pin level 1's certified plan (`cell.spillway [2, 1]`, then the run) against the Core, open the candidate through the
registry and engine and confirm it is not available; interface tests `EROPlayUITests` and `EROReplayUITests` (namespace
`ERO`) in a new serial chunk `f4`; the Release simulator build and symbol check run as evidence (`ErosionPainterGolden`
is forbidden since feature 528, `acceptanceScenarios` already). Feature 528's regression is re-run for all-level
solvability. Research: [research.md](research.md). Data: [data-model.md](data-model.md). Contract:
[contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

**Prerequisites recorded first**: R02-G23-04 … R02-G23-07 (features 524 … 527) recorded pass by 2026-11-29 and
R02-G23-08 (feature 528) recorded before this feature's implementation starts; the stars, level picker, tutorial
dismissal and schema 2 (525), the announcements and Sound (526), the replay, traces and schema 3 (527) and
`ErosionPainterGolden` with `scripts/erosion_painter_regression.py` (528) are in code.

## Technical Context

**Language/Version**: Swift 6, XCTest (interface tests and app unit tests), swift-testing (package tests), Python 3
(release checks).
**Primary dependencies**: ErosionPainterCore and ErosionPainterExperience; VisualCoreExperience
(`MigrationExample`, `ExperienceSnapshot`, `DigestBuilder`); the app's registry, `DebugLaunch` and UI test support.
**Testing**: host `swift test --package-path Packages/ExperiencesRound02`; `xcodebuild_package.py --only-testing
ErosionPainterExperienceTests` on `sim-27.2`; `release_check.py --only app-build-for-testing-ios27 app-unit-ios27
app-ui-ios27-f4 app-release-build app-release-symbols`; the 528 regression.
**Constraints**: no new target; Erosion Painter stays in `candidates`; no device; `xcodegen generate` after the new
UI test folder (memory xcodegen-after-new-app-files); the chunk key `f4` grepped free in `scripts/release_check.py`
(2026-11-29: `UI_CHUNKS` ends at `e4`, no `"f4"` anywhere; memory ui-chunk-keys-unique); no UI class uses `ERO`.
**Counted bounds**: 3 interface tests (2 play, 1 replay), each under 90 s plus about 30 s of automation-session setup
per launch (the relaunch test: 90 + 2 × 30 = 150 s, inside the 180 s per-test allowance); a press retried at most 3
times and counted only when its value or the actions-left count moves; at most 2 Column + and 1 Row + press to reach
(2, 1); the replay of level 1's two-step trace (spillway, run) stepped at most 4 times; 2 stored examples; 4 app
unit tests; host example tests under 10 s each; `identifierNames` 55 names.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| II App-Neutral Public API | PASS — the examples live in the game's Core; the app only registers them. |
| IV Host-Testable Domain Logic, Test-First | PASS — the examples are host-tested before the app uses them. |
| V Implementation Before Devices | PASS — no device; D1–D3 journeys wait (feature 530). |
| VI Evidence Over Assertion | PASS — interface, unit, release, symbol and regression runs are recorded checks. |
| VII Native, Accessible UI | PASS — identifiers sit beside the existing labels and values; the list is pinned. |
| XI One App and Stable Experience Identity | PASS — one target; `r02-g23.erosion-painter` unchanged; 1 → 3, 2 → 3. |
| XII One Purchase and No Advertising | PASS — free; nothing sold. |
| XIII Code-Driven Visuals | PASS — no visual change; the shaders of features 523 and 526 are untouched. |

Post-design re-check: PASS (the contract adds only Core examples and a test of the name list; no renderer, target or
sale).

## Project Structure

```text
Packages/ExperiencesRound02/ErosionPainter/Core/ErosionPainterSchemaExamples.swift          new  examples (lead)
Packages/ExperiencesRound02/ErosionPainter/CoreTests/ErosionPainterSchemaExampleTests.swift new  restore (lead)
Packages/ExperiencesRound02/ErosionPainter/ExperienceTests/ErosionPainterIdentifierTests.swift  new (lead)
Apps/VisualCore/App/ExperienceRegistry.swift                          edit  examples, comment (lead)
Apps/VisualCore/Tests/Unit/AppModelTests.swift                        edit  examples, level 1 pins, candidate (agent B)
Apps/VisualCore/Tests/UI/ErosionPainter/EROSupport.swift            new   (agent C)
Apps/VisualCore/Tests/UI/ErosionPainter/EROPlayUITests.swift        new   (agent C)
Apps/VisualCore/Tests/UI/ErosionPainter/EROReplayUITests.swift      new   (agent C)
scripts/release_check.py, scripts/test_scripts.py                     edit  chunk f4 serial (lead)
project.yml + xcodegen                                                regenerate for the new UI test folder (lead)
docs/architecture/erosion-painter.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md (lead)
```

**Dependency graph**: R02-G23-08 recorded → baselines → examples, identifier test and registration (lead) → {app unit
tests (B), interface tests (C), chunk `f4` and xcodegen (lead)} → release build and symbols, regression → docs,
round-two host chunks, script tests, rendering and reference runs → converge, seal, record.

**Migration**: none of the format; the examples prove 1 → 3 and 2 → 3 through features 525 and 527's steps.
**Rollback**: revert the commits; the registration without `examples:` and chunk `f4` removed restore today's state.
**CI**: `ErosionPainter` is already in round-two host half b's filter (`.github/workflows/ci.yml`); the new example
and identifier tests join it; the interface chunk runs locally as gate evidence only, as `e4` does; check the record
push's run with `gh run list`.

## Parallel work

The lead writes the examples, the identifier test, the registration, chunk `f4` and xcodegen first (shared files); then
agent B (app unit tests) and agent C (interface tests) work on their separate files in isolated copies; the lead
builds, runs, retests every agent result and records.
