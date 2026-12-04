# Implementation Plan: R03-G03-10 — Prism Symphony: Implementation lock and device-ready production packaging

**Branch**: `r03-g03-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

Prism Symphony becomes a registered candidate of the one app, ready for its integration gate X-R03-G03, with a hashed
package and a device-row definition. R03-G02-10 (Ripple Clockwork) is the model. The part of the scenario builders
that both earlier games repeat word for word is lifted first (owner ruling 2026-12-03; Clarifications Q1):

- **Shared (VisualCoreExperience, pure):** `ArchivedScenarioGame` (a protocol: a game's opening, moves, analog moves,
  injections, frame probes, seed and round) and `ArchivedScenarioBuilder<Game>` (the manifest assembly: the nine
  standard scenarios, `full-playthrough`, `hero`, the twelve-condition acceptance dispatch and the fault-kind dispatch
  over `ArchivedScenarioPlan` and `ScenarioScript`, exactly as both games hold them today).
- **Helix and Ripple adoption:** `HarmonicHelixScenarios` and `RippleClockworkScenarios` keep their public names and
  forward to the builder; their files keep only their moves. Their `scenario-manifest.json` files are regenerated and
  must be byte-identical; their package manifests are renewed for the edited files only.
- **Prism (Scene, pure):** `PrismSymphonyScenarios` (the game's `ArchivedScenarioGame` conformance, 141 scenarios),
  `PrismSymphonyFrameProbes` and `PrismSymphonyExperienceCore.schemaOneMigrationExample()`.
- **Prism (Experience, iOS):** `PrismSymphonyPresenter` (an `ExperiencePresenter`) and `PrismSymphonyExperience` (id
  and factory), on the shared `HostedUIView` and `SingleViewHost`.
- **App:** `project.yml` links three more products; `ExperienceRegistry.candidates` holds `prismSymphony`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row.
- **Scripts and docs:** the package-manifest table gains Prism (the device-row check is generic); release-check steps
  `package-manifest-r03-g03` and `device-rows-r03-g03`; `prism_symphony_regression.py` gains `package`;
  `docs/apps/prism-symphony/package-manifest.json`, `device-rows.json`, `device-campaign.md`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library.
- **Primary dependencies:** existing only: VisualCoreExperience (`ExperienceCore`, `ExperienceInput`,
  `ScenarioManifest`, `ScenarioSpec`, `ScenarioStep`, `ScenarioExpectations`, `ArchivedScenarioPlan`,
  `ScenarioScript`), VisualCoreExperienceHost (`ExperiencePresenter`, `ExperienceActionPort`, `FrameProbe`),
  VisualCoreRendering (GL host), VisualCoreUI (`HostedUIView`, `SingleViewHost`).
- **Storage:** `scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; written only with
  `UPDATE_SCENARIO_MANIFEST=1`), `package-manifest.json` (schema 1; only with `--write`), `device-rows.json` (schema 1
  of feature 310).
- **Testing:** Swift Testing on the host (`swift test --package-path Packages/VisualCore --filter
  ArchivedScenarioBuilder`, `swift test --package-path Packages/ExperiencesRound03 --filter
  "PrismSymphonyScenario|RippleClockworkScenario|HarmonicHelixScenario"`) and on sim-27.2 / sim-26.5
  (`scripts/xcodebuild_package.py`); app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build
  once, then `--only-testing` chunks); `scripts/test_scripts.py` alone.
- **Target platform:** iOS 26+ app; macOS host for the pure targets.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); every run < 540 s; the presenter compiles
  shaders in `setup`; teardown leaves zero live GL objects.
- **Memory budget:** the presenter holds one lit drawing (one level, one tier) and the UIKit views; R03-G03-09
  measured +0.18 MB over 12 cycles; the presenter test repeats 12 open/close cycles with growth under 2 MiB.
- **Constraints:** no clock, random source, network or purchase code; the candidate stays unavailable; no device
  contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.
- **Scale:** 100 levels, 141 scenarios, 8 device rows, about 90 hashed files.

No NEEDS CLARIFICATION remains (research.md R1 … R7).

## Constitution Check

| Principle | Status |
|---|---|
| I One app | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| II Launch scope, no placeholders | Pass: real scenarios through the real core; the candidate is hidden, not stubbed. |
| III Money | Pass: premium via the shared entitlement gate; no store code in the experience. |
| IV Visuals are code | Pass: the existing GL drawing and five pinned programs; screenshots from the renderer. |
| V Implementation before devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Owner-only actions | Pass: signing and device handling written as owner steps; nothing done. |
| IX Evidence | Pass: run-check attestations; named-reason checks for package manifest and device rows. |
| X Completed work stays | Pass: both earlier manifests, digests, pins and saves byte-identical; Prism core unchanged. |
| XIII Reuse | Pass: the scenario builder lifted into VisualCoreExperience; one table row per script. |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<PrismSymphonyPresenter>
                               │  core: PrismSymphonyExperienceCore (R03-G03-08, CPU truth, digest v2)
                               │  draw(core, tier) ─► PrismSymphonySceneCompiler ─► PrismSymphonyLitDrawing (GL)
                               │                       (geometry drawing as the fallback)
                               │  makeControls ─► SwiftUI panel + HostedUIView(SingleViewHost(InputView)) + guide
                               │  pointer ─► PrismSymphonyInteraction ─► port.send(control, values)
                               │  probes(core) ─► PrismSymphonyFrameProbes (backdrop corners, `dark`)
verify_experiences.py ──► scenario-manifest.json ◄── PrismSymphonyScenarios (moves)
                                                       └─ ArchivedScenarioBuilder<PrismSymphonyScenarios>
                                                            ├─ ArchivedScenarioPlan
                                                            └─ ScenarioScript<PrismSymphonyExperienceCore>
check_package_manifest.py ──► package-manifest.json (sha256 of tracked files, 5 shader pins)
check_device_rows.py ──► device-rows.json (pending rows PS-D1 … PS-D8)
```

Package dependency graph: Core ← Scene ← Experience (unchanged); Scene → VisualCoreExperience (already); Experience →
VisualCoreExperienceHost (new edge on the Prism Experience and ExperienceTests targets, as Ripple's have). No new
package. The app target adds `PrismSymphonyCore`, `PrismSymphonyScene`, `PrismSymphonyExperience`.

Context lifecycle: `setup` builds the lit drawing for the open level at the core's tier and compiles its programs;
`draw` recompiles meshes only when the snapshot key (level, prism settings, selection, tier) changes; `teardown`
releases every buffer and program and drops the drawing; a memory warning (`shedCaches`) drops meshes of other
tiers. Fail-closed: a setup or draw error goes to the shell's failure view (E-11); a GL program failure switches to
the geometry drawing (no probes); an undeclared control is refused before the core; a missing catalog makes
`prepare` throw `r03-g03.catalog`.

CPU renderer isolation: rules and digests never read pixels; probes are colour classes the runner reads at two
backdrop corners (the lit drawing clears to black: `dark`); the open level and the solved state are proven by the
scenario outcome and digests. Numeric stability is the core's (integer hues in Z_12, integer steps and ticks;
R03-G03-01/02).

## Swift boundary APIs (contracts/api.md has the full list)

- `ArchivedScenarioGame` (protocol) — `associatedtype Core: ExperienceCore`; static `experienceID`, `manifestSeed`,
  `manifestRound`, `playthroughLevels`, `idleSteps`, `reentryCycles`, `plan`, `frameProbes`, `solvedCode`;
  `opening(id:)`; the moves `open`, `win(_:firstSteps:gap:)`, `reach`, `playInput`, `playRejections`, `fail`,
  `watch`, `sweep(firstSteps:)`, `setToTarget`; the analog parts `nudge`, `nudgeBack`, `accessibilityPrelude`; the
  injections `zeroTickInjections`, `nanInjections`, `negativeInjections`, `excessInjections` (each a list of
  control and values; the first spends the case's ticks, the rest one step).
- `ArchivedScenarioBuilder<Game: ArchivedScenarioGame>` — `manifest(for:)`, `scenarios()`,
  `standardScenarios(id:initial:)`, `acceptanceScenario(row:id:initial:)`, `faultScenario(number:id:initial:)`.
- `PrismSymphonyScenarios` (conformance), `PrismSymphonyFrameProbes`, `PrismSymphonyExperienceCore
  .schemaOneMigrationExample()`, `PrismSymphonyExperience` (`id`, `make(id:storage:reduceMotion:reduceFlashing:)`),
  `PrismSymphonyPresenter`.
- No GLSL change.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreExperience/ArchivedScenarioBuilder.swift          (new, agent A)
Packages/VisualCore/Tests/VisualCoreExperienceTests/ArchivedScenarioBuilderTests.swift   (new, agent A)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixScenarios.swift            (agent B: adoption)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkScenarios.swift        (agent C: adoption)
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyScenarios.swift            (new, agent D)
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonySchemaExample.swift        (new, agent D)
Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonyScenarioTests.swift   (new, agent E)
Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyPresenter.swift        (new, agent F)
Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyExperience.swift       (new, agent F)
Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyPresenterTests.swift (new, agent G)
Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyFaultTests.swift     (new, agent H)
Packages/ExperiencesRound03/PrismSymphony/scenario-manifest.json                         (generated by lead)
Packages/ExperiencesRound03/Package.swift                                                (lead)
docs/apps/prism-symphony/device-rows.json, device-campaign.md        (new, agent I)
scripts/check_package_manifest.py                                    (agent I: one table row)
Apps/VisualCore/Tests/Unit/PrismSymphonyCandidateTests.swift         (new, agent J)
Apps/VisualCore/Tests/UI/PrismSymphony/PrismSymphonyUITests.swift    (new, agent J)
Apps/VisualCore/App/ExperienceRegistry.swift, project.yml            (lead)
Catalog/registrations.json, Catalog/experiences.json                 (lead; experiences.json via build_catalog.py)
scripts/release_check.py, scripts/prism_symphony_regression.py, scripts/test_scripts.py, scripts/ci_local.py
                                                                     (lead; agents hand test snippets as files)
docs/apps/{prism-symphony,ripple-clockwork,harmonic-helix}/package-manifest.json (generated, lead)
docs/api/visualcore-public-api.txt, README.md, Packages/*/README.md, docs/automatedtesting.md      (lead)
```

**Ownership:** one writer per file; at most ten agents. Agents draft in `scratchpad/r03-g03-10/<letter>/`, never
build, commit or run heavy tests; the lead installs, builds, generates the manifests, runs every check, ticks and
commits.

## Compile and test plan

1. Shared host: `swift test --package-path Packages/VisualCore --filter ArchivedScenarioBuilder`, then the full
   VisualCore host run; `check_public_api.py --update` then check; `check_documented_api.py`.
2. Adoption: for Helix and for Ripple, `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter <Game>Scenario`, then
   `git diff --exit-code` on the game's `scenario-manifest.json` (byte-identical), then the run without the switch;
   both package manifests `--write` then check.
3. Prism host: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter PrismSymphonyScenario`, then without; the schema
   example test.
4. Simulator (package): Prism presenter and fault tests on sim-27.2 then sim-26.5; Ripple and Helix scenario
   adoption needs no simulator run (pure Scene code).
5. App: `xcodegen generate`; `xcodebuild_app.py --action build-for-testing` on sim-27.2, then `test-without-building`
   chunks `PrismSymphonyCandidateTests`, `AppModelTests`, `PrismSymphonyUITests`.
6. Scripts: `check_package_manifest.py` (three games), `check_device_rows.py --experience r03-g03.prism-symphony`,
   `verify_experiences.py --only r03-g03.prism-symphony --dry-run`, the three regression commands, `test_scripts.py`
   alone, the release-check steps, `ci_local` mirror, the reference regression in two chunks, `validate_autocreator`.

Simulator matrix: iOS 27.2 (`sim-27.2`) for all; iOS 26.5 (`sim-26.5`) for the Prism package presenter and fault
tests and the regression command's sim26 part.

Deterministic fixture format: the VisualCore `ScenarioManifest` (schema 1; `controls`, `experience`, `kind` "game",
`round` 3, `scenarios` [name, seed, entries [steps, action {control, values}, result, digest], expect]), keys
sorted, LF, two-space indent.

Device automation prepared but disabled: the rows name the runner's scenarios and the UA-F13 campaign rows; nothing
runs on a device; every row "pending device campaign".

## Agent split

| Agent | Files | Hands over |
|---|---|---|
| A | `ArchivedScenarioBuilder.swift`, its tests | the protocol and builder |
| B | `HarmonicHelixScenarios.swift` | Helix's moves on the builder |
| C | `RippleClockworkScenarios.swift` | Ripple's moves on the builder |
| D | `PrismSymphonyScenarios.swift`, `PrismSymphonySchemaExample.swift` | Prism's moves, probes, example |
| E | `PrismSymphonyScenarioTests.swift` | replay twice, counts, size, switch, titles, example |
| F | `PrismSymphonyPresenter.swift`, `PrismSymphonyExperience.swift` | presenter and entry point |
| G | `PrismSymphonyPresenterTests.swift` | simulator presenter tests |
| H | `PrismSymphonyFaultTests.swift` | GL side of the 50 fault cases |
| I | `check_package_manifest.py`, `device-rows.json`, `device-campaign.md`, test snippet | rows |
| J | `PrismSymphonyCandidateTests.swift`, `PrismSymphonyUITests.swift` | app tests |

Waves: A first with B–D drafting against `contracts/api.md` (wave 1: A–D); the lead installs A, then B–D, proving
both earlier manifests byte-identical before Prism's is generated; wave 2: E–J.

## Pre-mortem: Chromatic logic visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on band-5 levels because many glass
prisms, three voice tubes with waveforms and chord rings at tier 0 exceed the frame budget, and the probe passes
anyway. *Causes guarded against:* meshes rebuilt every frame (the presenter caches by snapshot key); shader compile
on the first interactive frame (compiled in `setup`); probes that read the core instead of the frame (they are colour
classes the runner reads at pixels; the backdrop is cleared by every tier); tier ignored (the core's tier is passed
to the drawing; R03-G03-09 golden frames exist per tier); hues mistaken for one another (the shape-and-pattern clues
of R03-G03-07 stay on in the candidate). *Residual risk:* real frame pacing on D1–D3, which only rows PS-D2/PS-D3 can
measure.

## Complexity Tracking

None: no constitution deviation.
