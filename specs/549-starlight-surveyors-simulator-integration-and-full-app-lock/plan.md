# Implementation Plan: R02-G25-09 — Starlight Surveyors: simulator integration and full app lock

**Branch**: `549-starlight-surveyors-simulator-integration-and-full-app-lock` (spec directory only; work on `main`)
| **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

## Summary

Prove Starlight Surveyors inside the one app on the simulator while it stays a candidate, on feature 539's pattern. In
the host-tested `StarlightSurveyorsCore`: `StarlightSurveyorsExperienceCore.schemaOneExample()` and
`schemaTwoExample()` (stored migration examples, the envelope of `CrystalQuarrySchemaExamples`, seed 3_549). In the
experience: the 57 names `StarlightSurveyorsControls.identifierNames` pins (features 543 … 547 plus `target`, the
identifier the level description `Text(mirror.targetLabel)` gains) get a test that each carries the prefix and is
present in the panel source: 44 literal names once (with `target`), `failure` on two exclusive branches, and
the 12 gimbal names through the four interpolated templates (`turn-\(lower)-minus`, `turn-\(lower)-plus`,
`gimbal-\(lower)`, `inspect-gimbal-\(name)`) expanded over x, y and z. In the app: the registration stores both
examples (its comment "Snapshot schema 1, so no earlier example is stored yet" corrected to schema 3); app unit tests
restore them, pin level 1's certified plan (`turn (x, +1)`, `turn (z, −1)`, `zoom (−1)`, `lock`, `commit`) against
the Core, open the candidate through the registry and engine and confirm it is not available; interface tests
`STSPlayUITests` and `STSReplayUITests` (namespace `STS`) in a new serial chunk `h4`; the Release simulator build and
symbol check run as evidence (`StarlightSurveyorsGolden` is in `RELEASE_FORBIDDEN` since feature 548,
`acceptanceScenarios` already). Feature 548's regression is re-run for all-level solvability (100 levels). Research:
[research.md](research.md). Data: [data-model.md](data-model.md). Contract: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

**Prerequisites recorded first**: R02-G25-01 … R02-G25-07 (features 541 … 547) recorded pass, the last on
2026-11-30 at revision `b4a016a23`, and R02-G25-08 (feature 548, ready, baselines taken) recorded before this
feature's implementation starts; the stars, level picker, tutorial dismissal and schema 2 (545), the announcements,
Sound and adjustable gimbal and zoom values (546), the replay, traces and schema 3 (547) and `StarlightSurveyorsGolden`
with `scripts/starlight_surveyors_regression.py` (548, both present in the working tree, 548 not yet recorded) are
in code.

## Technical Context

**Language/Version**: Swift 6, XCTest (interface tests and app unit tests), swift-testing (package tests), Python 3
(release checks).
**Primary dependencies**: StarlightSurveyorsCore and StarlightSurveyorsExperience; VisualCoreExperience
(`MigrationExample`, `ExperienceSnapshot`, `DigestBuilder`, `MigrationChain`); the app's registry, `DebugLaunch`
(`-vcCandidates`) and UI test support (`VC.reset`, `VC.skipWelcome`, `VC.openExperience`).
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`;
`xcodebuild_package.py --only-testing StarlightSurveyorsExperienceTests` on `sim-27.2`; `release_check.py --only
app-build-for-testing-ios27 app-unit-ios27`, `--only app-build-for-testing-ios27 app-ui-ios27-h4`, `--only
app-release-build app-release-symbols`; `python3 scripts/starlight_surveyors_regression.py` (feature 548).
**Constraints**: no new target; Starlight Surveyors stays the one entry of `ExperienceRegistry.candidates`; no device;
`xcodegen generate` after the new UI test folder (`project.yml` already sources `Apps/VisualCore/Tests/UI`; memory
xcodegen-after-new-app-files); the chunk key `h4` grepped free in `scripts/release_check.py` (2026-11-30: `UI_CHUNKS`
ends at `g4`, Crystal Quarry's; no `"h4"` in `UI_CHUNKS` or `SERIAL_CHUNKS`; memory ui-chunk-keys-unique); no UI
class, folder or helper uses `STS` (`SS` is Shader Studio's, `SSE` Solar System Explorer's, `SC` Starlit
Cartouche's); the certified length is `StarlightSurveyorsProgress.certifiedLength(solution.moves)` (3), never
`solution.moves.count` (4: the lock is a move); no type name contains a denylisted word (memory
projectm-denylist-names).
**Counted bounds**: 3 interface tests (2 play, 1 replay), each under 90 s plus about 30 s of automation-session setup
per launch (the relaunch test: 90 + 2 × 30 = 150 s, inside the 180 s per-test allowance); a press retried at most 3
times and counted only when its value or the actions-left count moves; exactly 1 Turn X + press (x 47 → 48 steps,
"235°" → "240°"), 1 Turn Z − press (z 56 → 55, "280°" → "275°"), 1 Zoom − press (10 → 8 quarters, "2.5×, setting
2 of 2" → "2×, setting 1 of 2"), each spending one action (9 → 8 → 7 → 6), then 1 Lock and 1 Commit spending nothing;
no Turn Y row on level 1 and no Zoom + press (level 1 starts at its last setting); the replay of level 1's five-step
trace stepped at most 5 times; 2 stored examples; 4 app unit tests; host example tests under 10 s each;
`identifierNames` 57 names (44 literal incl. the new `target`, `failure`, 12 from 4 templates).

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — no renderer change; the OpenGL ES → ANGLE → Metal path of features 543 and 546. |
| II App-Neutral Public API | PASS — the examples live in the game's Core; the app only registers them. |
| II-a Preserve the Reference | PASS — the seven-step reference regression in two chunks (reference-1, -2). |
| III Explicit GPU Lifecycle | PASS — no GPU code is added. |
| IV Host-Testable Domain Logic, Test-First | PASS — the examples are host-tested before the app uses them. |
| V Implementation Before Devices | PASS — no device; D1–D3 journeys wait (feature 550). |
| VI Evidence Over Assertion | PASS — interface, unit, release, symbol and regression runs are recorded checks. |
| VII Native, Accessible UI | PASS — identifiers sit beside the existing labels and values; the list is pinned. |
| VIII Public Apple APIs, Privacy | PASS — XCTest and SwiftUI accessibility only; no data leaves the device. |
| IX Bounded Untrusted Input | PASS — the stored examples go through the existing bounded restore and migration chain. |
| X Licensing and Provenance | PASS — no third-party material; tests and examples are written here. |
| XI One App, Stable Identity | PASS — one target; `r02-g25.starlight-surveyors` unchanged; 1 → 3, 2 → 3. |
| XII One Purchase and No Advertising | PASS — free; nothing sold. |
| XIII Code-Driven Visuals | PASS — no visual change; the shaders of features 543 and 546 are untouched. |

Post-design re-check: PASS (the contract adds only Core examples, the `target` identifier on an existing text and a
test of the name list; no renderer, app target or sale).

## Project Structure

```text
Packages/ExperiencesRound02/StarlightSurveyors/Core/StarlightSurveyorsSchemaExamples.swift        new  (lead)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsSchemaExampleTests.swift  new (lead)
Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsIdentifierTests.swift  new (lead)
Packages/ExperiencesRound02/StarlightSurveyors/Experience/StarlightSurveyorsControls.swift  edit  `target` (lead)
Apps/VisualCore/App/ExperienceRegistry.swift                          edit  examples, comment (lead)
Apps/VisualCore/Tests/Unit/AppModelTests.swift                        edit  examples, level 1 pins, candidate (agent B)
Apps/VisualCore/Tests/UI/StarlightSurveyors/STSSupport.swift          new   (agent C)
Apps/VisualCore/Tests/UI/StarlightSurveyors/STSPlayUITests.swift      new   (agent C)
Apps/VisualCore/Tests/UI/StarlightSurveyors/STSReplayUITests.swift    new   (agent C)
scripts/release_check.py, scripts/test_scripts.py                     edit  chunk h4 serial (lead)
VisualCore.xcodeproj (untracked) via xcodegen generate --spec project.yml   regenerate for the new folder (lead)
docs/architecture/starlight-surveyors.md, Packages/ExperiencesRound02/README.md, docs/automatedtesting.md (lead)
```

**Dependency graph**: R02-G25-08 recorded → baselines → examples, identifier test and registration (lead) → {app unit
tests (B), interface tests (C), chunk `h4` and xcodegen (lead)} → release build and symbols, regression → docs,
round-two host chunks, script tests, rendering and reference runs → converge, seal, record.

**Migration**: none of the format; the examples prove 1 → 3 and 2 → 3 through features 545 and 547's steps
(`migratedToSchemaTwo`, `migratedToSchemaThree`).
**Rollback**: revert the commits; the registration without `examples:` and chunk `h4` removed restore today's state.
**CI**: `StarlightSurveyors` is already in round-two host half b's filter (`.github/workflows/ci.yml`); the new example
and identifier tests join it; the interface chunk runs locally as gate evidence only, as `g4` does; check the record
push's run with `gh run list`.

**Evidence checks** (`.autonomy/migration/checks/R02-G25-09.<name>.json`; names and commands as R02-G24-09's, the
round-two filters and Starlight scopes as R02-G25-07/08's):

- `baseline-host`, `host-full`: `swift test --package-path Packages/VisualCore`.
- `baseline-timing`: `env VC_TIMING_ASSERTS=1 swift test --package-path Packages/VisualCore --filter` and the five
  timing tests of R02-G25-08's check.
- `baseline-round02-1`, `round02-host-1`: `swift test --package-path Packages/ExperiencesRound02 --filter
  'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'`; `-2`, `-3c`, `-3e`, `-3f` of
  both with R02-G25-08's filters.
- `host`: `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors`.
- `sim-27`: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme
  ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests`.
- `app-unit`: `python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27`.
- `app-ui`: `python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-h4`.
- `release`: `python3 scripts/release_check.py --only app-release-build app-release-symbols`.
- `regression`: `python3 scripts/starlight_surveyors_regression.py`.
- `script-tests`: `python3 scripts/test_scripts.py`.
- `rendering-27`, `rendering-26`: `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering
  --scheme VisualCoreRendering-Package --destination sim-27.2` (`sim-26.5`) `--action test`.
- `experiences`: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesCreative --scheme
  ExperiencesCreative-Package --destination sim-27.2 --action test`.
- `reference-1`: `python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`; `reference-2`: `python3 scripts/release_check.py --only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`.

## Parallel work

The lead writes the examples, the identifier test, the registration, chunk `h4` (with
`test_starlight_surveyors_ui_chunk`) and xcodegen first (shared files); then agent B (app unit tests) and agent C
(interface tests) work on their separate files in isolated copies; the lead builds, runs, retests every agent result
and records.
