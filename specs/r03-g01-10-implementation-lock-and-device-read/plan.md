# Implementation Plan: R03-G01-10 — Harmonic Helix: Implementation lock and device-ready production packaging

**Branch**: `r03-g01-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

Harmonic Helix becomes a registered candidate of the one app, ready for its integration gate X-R03-G01, with a hashed
package and a device-row definition. Nothing new is invented for the game: the presenter adapts the drawing, input,
guide and level-list pieces of R03-G01-04 … 07 to the shared experience host; the scenarios are played through the
experience core of R03-G01-08; the round-two adoption (feature 543) and device-row features (310 … 550) are the
patterns.

- **Scene (pure):** `HarmonicHelixScenarios` builds the 141-scenario manifest (9 standard, `full-playthrough`,
  `hero`, 80 acceptance, 50 fault); `HarmonicHelixExperienceCore.schemaOneExample()` gives the schema-1 example.
- **Experience (iOS):** `HarmonicHelixPresenter` (an `ExperiencePresenter`) and `HarmonicHelixExperience` (id and
  factory, as `StarlightSurveyorsExperience`).
- **App:** `project.yml` links `ExperiencesRound03` (three products); `ExperienceRegistry.candidates` holds
  `harmonicHelix`; `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row.
- **Scripts and docs:** `scripts/check_package_manifest.py` with `docs/apps/harmonic-helix/package-manifest.json`;
  `docs/apps/harmonic-helix/device-rows.json` and `device-campaign.md`; `check_device_rows.py` learns round three;
  release-check steps `package-manifest-r03-g01` and `device-rows-r03-g01`; the regression command gains a
  `package` part.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library.
- **Primary dependencies:** existing only: VisualCoreExperience (`ExperienceCore`, `ScenarioManifest`,
  `ScenarioStep`, `ScriptedAction`), VisualCoreExperienceHost (`ExperiencePresenter`, `ExperienceShell`,
  `ExperienceActionPort`, `FrameProbe`), VisualCoreRendering (GL host), VisualCoreUI (shared accessibility), SwiftUI
  `UIViewRepresentable` for the UIKit views.
- **Storage:** `scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB), `package-manifest.json` (schema 1),
  `device-rows.json` (schema 1 of feature 310). The manifest is written only with `UPDATE_SCENARIO_MANIFEST=1`; the
  package manifest only with `check_package_manifest.py --write`.
- **Testing:** Swift Testing on the host (`swift test --package-path Packages/ExperiencesRound03 --filter
  HarmonicHelixScenario`) and on sim-27.2 / sim-26.5 (`scripts/xcodebuild_package.py`); app unit and UI tests through
  `scripts/xcodebuild_app.py` on sim-27.2 (build once, then `--only-testing` chunks); `scripts/test_scripts.py`.
- **Target platform:** iOS 26+ app; macOS 15 host for the pure targets.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); every run < 540 s; presenter setup
  compiles shaders during preparation; teardown leaves zero live GL objects.
- **Memory budget:** the presenter holds one lit drawing (meshes of one level at one tier) and the UIKit views;
  R03-G01-09 measured a 30 MB footprint, flat over 12 cycles; the presenter test repeats 12 open/close cycles with
  growth under 2 MiB.
- **Constraints:** no clock in rules, no random source, no network, no purchase code; the candidate stays
  unavailable; no device contact; no change to VisualCore or VisualCoreRendering (no API baseline change).
- **Scale:** 100 levels, 141 scenarios, 8 device rows, about 60 hashed files.

## Constitution Check

| Principle | Status |
|---|---|
| I One app | Pass: packages linked into the one app; a candidate; no target, bundle id or scheme. |
| II Launch scope, no placeholders | Pass: real scenarios through the real core; the candidate is hidden, not stubbed. |
| III Money | Pass: premium via the shared entitlement gate; no store code in the experience. |
| IV Visuals are code | Pass: the existing GL drawing; screenshots come from the renderer. |
| V Implementation before devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Owner-only actions | Pass: signing and device handling written as owner steps; nothing done. |
| IX Evidence | Pass: run-check attestations; the package manifest and device-row checks are named-reason checks. |
| X Completed work stays | Pass: R03-G01-08's seed opening and checked restore unchanged (research R3). |
| XIII Reuse | Pass: no shared-package change; patterns copied from features 543 and 310 … 550. |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<HarmonicHelixPresenter>
                               │  core: HarmonicHelixExperienceCore (R03-G01-08, CPU truth, digest v2)
                               │  draw(core, tier) ─► HelixSceneCompiler ─► HarmonicHelixLitDrawing (GL)
                               │  makeControls ─► SwiftUI wrapper: InputView + GuideView + LevelListView
                               │  pointer ─► HarmonicHelixInteraction ─► port.send(control, values)
                               │  probes(core) ─► HarmonicHelixFrameProbes (backdrop colour classes)
verify_experiences.py ──► scenario-manifest.json (HarmonicHelixScenarios) ──► same shell
check_package_manifest.py ──► package-manifest.json (sha256 of tracked files)
check_device_rows.py ──► device-rows.json (pending rows)
```

Package dependency graph (unchanged): Core ← Scene ← Experience; Experience → VisualCoreRendering, VisualCoreUI,
VisualCoreExperienceHost (iOS only). The app target adds `HarmonicHelixCore`, `HarmonicHelixScene`,
`HarmonicHelixExperience`.

Context lifecycle: `setup` builds the lit drawing for the open level at the core's tier and compiles its programs;
`draw` recompiles meshes only when the level, the dial settings or the tier changed (the snapshot key); `teardown`
releases every buffer and program (`releaseGPU`) and drops the drawing; `shedCaches` drops meshes of other tiers.
Fail-closed: a setup or draw error propagates to the shell's failure view (E-11); an unknown control is refused by the
core; a missing catalog makes `prepare` throw a typed failure.

CPU renderer isolation: rules and digests never read pixels. The frame probes are colour classes the runner reads
from the drawn frame (two backdrop corners, none on the fallback drawing; corrected at converge, T-027); the open level
and the solved state are proven by the scenario outcome and digests. Numeric stability is the core's (integer dial
steps, quantized phases; R03-G01-02).

## Project Structure

```text
Packages/ExperiencesRound03/
  Package.swift                                              (lead: Scene test resources unchanged; Experience test
                                                              target unchanged; comment about candidate linking)
  HarmonicHelix/scenario-manifest.json                       (generated by lead)
  HarmonicHelix/Scene/HarmonicHelixScenarios.swift           (new, agent A)
  HarmonicHelix/Scene/HarmonicHelixSchemaExample.swift       (new, agent A: schemaOneExample)
  HarmonicHelix/SceneTests/HarmonicHelixScenarioTests.swift  (new, agent B)
  HarmonicHelix/Experience/HarmonicHelixPresenter.swift      (new, agent C)
  HarmonicHelix/Experience/HarmonicHelixExperience.swift     (new, agent C)
  HarmonicHelix/ExperienceTests/HarmonicHelixPresenterTests.swift  (new, agent D)
  HarmonicHelix/ExperienceTests/HarmonicHelixFaultTests.swift      (new, agent D)
Apps/VisualCore/
  App/ExperienceRegistry.swift                               (lead: imports, candidates, harmonicHelix)
  Tests/Unit/HarmonicHelixCandidateTests.swift               (new, agent G)
  Tests/Unit/AppModelTests.swift                             (lead: synthetic candidate id moves to r03-g02)
  Tests/UI/HarmonicHelixUITests.swift                        (new, agent G)
project.yml                                                  (lead)
Catalog/registrations.json, Catalog/experiences.json         (lead; experiences.json via build_catalog.py)
scripts/check_package_manifest.py                            (new, agent E)
scripts/check_device_rows.py                                 (agent F: round-three task discovery)
scripts/release_check.py, scripts/harmonic_helix_regression.py, scripts/test_scripts.py   (lead; agents E and F hand
                                                              over their test classes as separate files)
docs/apps/harmonic-helix/package-manifest.json               (generated by lead)
docs/apps/harmonic-helix/device-rows.json, device-campaign.md (new, agent F)
README.md, docs/automatedtesting.md                          (lead)
```

**Ownership:** one writer per file. Agents A–G draft in scratchpad copies of the repository, never build, commit or
run heavy tests; the lead installs, builds, generates the manifests, runs every check, ticks and commits.

## Compile and test plan

1. Host: `swift build` of the package, then `swift test --filter HarmonicHelixScenario` (manifest regeneration with
   `UPDATE_SCENARIO_MANIFEST=1`, then a run without it) and `--filter HarmonicHelixSchemaExample`.
2. Simulator (package): `xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   HarmonicHelixExperienceTests/HarmonicHelixPresenterTests` (and FaultTests), then sim-26.5.
3. App: `xcodegen generate`; `xcodebuild_app.py --action build-for-testing` on sim-27.2, then
   `test-without-building` chunks for `HarmonicHelixCandidateTests`, `AppModelTests`, `HarmonicHelixUITests`.
4. Scripts: `check_package_manifest.py`, `check_device_rows.py --experience r03-g01.harmonic-helix`,
   `verify_experiences.py --only r03-g01.harmonic-helix --dry-run`, `test_scripts.py` (alone), `release_check.py`
   steps, `ci_local` mirror.

Simulator matrix: iOS 27.2 (`sim-27.2`) for all; iOS 26.5 (`sim-26.5`) for the package presenter tests.

Deterministic fixture format: the scenario manifest is the VisualCore `ScenarioManifest` (schema 1: `controls`,
`experience`, `kind` "game", `round` 3, `scenarios` [name, seed "0", entries [steps, action {control, values},
result, digest], expect {initialDigest, finalDigest, outcome, probes, resetDigest}]), keys sorted, LF, two-space
indent, as the round-two manifests.

Device automation prepared but disabled: the device rows name the runner's scenarios and the UA-F13 campaign rows;
nothing runs on a device; every row "pending device campaign".

## Agent split

| Agent | Files | Hands over |
|---|---|---|
| A | `HarmonicHelixScenarios.swift`, `HarmonicHelixSchemaExample.swift` | builder and example |
| B | `HarmonicHelixScenarioTests.swift` | tests (replay twice, counts, size, regeneration switch) |
| C | `HarmonicHelixPresenter.swift`, `HarmonicHelixExperience.swift` | presenter and entry point |
| D | `HarmonicHelixPresenterTests.swift`, `HarmonicHelixFaultTests.swift` | simulator tests |
| E | `check_package_manifest.py`, `package_manifest_tests.py` (handover) | script and its test class |
| F | `check_device_rows.py`, `device-rows.json`, `device-campaign.md`, `device_rows_tests.py` | rows, tests |
| G | `HarmonicHelixCandidateTests.swift`, `HarmonicHelixUITests.swift` | app tests |

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on band-5 levels because three
braided spirals with interference heightfields at tier 0 exceed the frame budget, and the probe passes anyway.
*Causes guarded against:* meshes rebuilt every frame (the presenter caches by snapshot key); shader compile on the
first interactive frame (compiled in `setup`); probes that read pixels (they read the core); tier ignored (the core's
tier is passed to the drawing and the governor steps down; R03-G01-09 golden frames per tier). *Residual risk:* real
frame pacing on D1–D3, which only the device rows HH-D2/HH-D3 can measure.

## Complexity Tracking

None: no constitution deviation.
