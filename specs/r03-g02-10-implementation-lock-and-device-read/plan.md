# Implementation Plan: R03-G02-10 — Ripple Clockwork: Implementation lock and device-ready production packaging

**Branch**: `r03-g02-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

Ripple Clockwork becomes a registered candidate of the one app, ready for its integration gate X-R03-G02, with a
hashed package and a device-row definition. R03-G01-10 (Harmonic Helix) is the model, and what it wrote that is not
about Helix is lifted first (owner ruling 2026-12-03):

- **Shared (VisualCoreExperience, pure):** `ArchivedScenarioPlan` (the round-three acceptance-row and fault-case
  table: conditions, fault kinds, names, archived levels, ticks, titles, from a game's code, level prefix and 80
  seeds) and `ScenarioScript<Core: ExperienceCore>` (the scenario builder's script: steps, entries with results and
  digests, expectations, broken flag, `ScenarioSpec` output).
- **Shared (VisualCoreUI, iOS):** `HostedUIView` (a SwiftUI host for a presenter-owned UIKit view) and
  `SingleViewHost` (a UIKit container showing one view at a time, pinned to its bounds, cancelling the old one).
- **Helix adoption:** `HarmonicHelixScenarios` uses both shared types (its public names stay, forwarding);
  `HarmonicHelixPresenter` uses the two UI types. Its `scenario-manifest.json` is regenerated and must be
  byte-identical; its package manifest is renewed for the edited files only.
- **Ripple (Scene, pure):** `RippleClockworkScenarios` (141 scenarios) and
  `RippleClockworkExperienceCore.schemaOneMigrationExample()`.
- **Ripple (Experience, iOS):** `RippleClockworkPresenter` (an `ExperiencePresenter`) and `RippleClockworkExperience`
  (id and factory).
- **App:** `project.yml` links three more products; `ExperienceRegistry.candidates` holds `rippleClockwork`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row.
- **Scripts and docs:** the package-manifest table gains Ripple (with per-experience shader names); release-check
  steps `package-manifest-r03-g02` and `device-rows-r03-g02`; `ripple_clockwork_regression.py` gains `package`;
  `docs/apps/ripple-clockwork/package-manifest.json`, `device-rows.json`, `device-campaign.md`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, `@MainActor` presenter and UI glue); Python 3 standard library.
- **Primary dependencies:** existing only: VisualCoreExperience (`ExperienceCore`, `ExperienceInput`,
  `ScenarioManifest`, `ScenarioSpec`, `ScenarioStep`, `ScriptedAction`, `ScenarioExpectations`, `DigestBuilder`),
  VisualCoreExperienceHost (`ExperiencePresenter`, `ExperienceActionPort`, `FrameProbe`), VisualCoreRendering (GL
  host), VisualCoreUI, SwiftUI `UIViewRepresentable`.
- **Storage:** `scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; written only with
  `UPDATE_SCENARIO_MANIFEST=1`), `package-manifest.json` (schema 1; only with `--write`), `device-rows.json` (schema 1
  of feature 310).
- **Testing:** Swift Testing on the host (`swift test --package-path Packages/VisualCore --filter
  "ArchivedScenarioPlan|ScenarioScript"`, `swift test --package-path Packages/ExperiencesRound03 --filter
  "RippleClockworkScenario|HarmonicHelixScenario"`) and on sim-27.2 / sim-26.5 (`scripts/xcodebuild_package.py`);
  VisualCoreUI tests on sim-27.2; app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build once,
  then `--only-testing` chunks); `scripts/test_scripts.py` alone.
- **Target platform:** iOS 26+ app; macOS host for the pure targets.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); every run < 540 s; the presenter compiles
  shaders in `setup`; teardown leaves zero live GL objects.
- **Memory budget:** the presenter holds one lit drawing (one level, one tier) and the UIKit views; R03-G02-09
  measured a flat footprint over 12 cycles; the presenter test repeats 12 open/close cycles with growth under 2 MiB.
- **Constraints:** no clock, random source, network or purchase code; the candidate stays unavailable; no device
  contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.
- **Scale:** 100 levels, 141 scenarios, 8 device rows, about 80 hashed files.

## Constitution Check

| Principle | Status |
|---|---|
| I One app | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| II Launch scope, no placeholders | Pass: real scenarios through the real core; the candidate is hidden, not stubbed. |
| III Money | Pass: premium via the shared entitlement gate; no store code in the experience. |
| IV Visuals are code | Pass: the existing GL drawing and seven pinned programs; screenshots from the renderer. |
| V Implementation before devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Owner-only actions | Pass: signing and device handling written as owner steps; nothing done. |
| IX Evidence | Pass: run-check attestations; named-reason checks for package manifest and device rows. |
| X Completed work stays | Pass: Helix's manifest, digests, pins and saves byte-identical; R03-G02-08 core unchanged. |
| XIII Reuse | Pass: scenario plan, script and UI glue lifted into VisualCore packages; one table row per script. |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<RippleClockworkPresenter>
                               │  core: RippleClockworkExperienceCore (R03-G02-08, CPU truth, digest v2)
                               │  draw(core, tier) ─► RippleClockworkSceneCompiler ─► RippleClockworkLitDrawing (GL)
                               │                       (geometry drawing as the fallback)
                               │  makeControls ─► SwiftUI panel + HostedUIView(SingleViewHost(InputView)) + guide
                               │  pointer ─► RippleClockworkInteraction ─► port.send(control, values)
                               │  probes(core) ─► RippleClockworkFrameProbes (backdrop corners, `dark`)
verify_experiences.py ──► scenario-manifest.json ◄── RippleClockworkScenarios
                                                       ├─ ArchivedScenarioPlan (VisualCoreExperience)
                                                       └─ ScenarioScript<RippleClockworkExperienceCore>
check_package_manifest.py ──► package-manifest.json (sha256 of tracked files, 7 shader pins)
check_device_rows.py ──► device-rows.json (pending rows RC-D1 … RC-D8)
```

Package dependency graph: Core ← Scene ← Experience (unchanged); Scene → VisualCoreExperience (already); Experience →
VisualCoreRendering, VisualCoreUI (already) and VisualCoreExperienceHost, VisualCoreParameters (new edges of the
Ripple Experience and ExperienceTests targets, as Helix's have; analyze A1, T-029). No new package. The app target adds
`RippleClockworkCore`, `RippleClockworkScene`, `RippleClockworkExperience`.

Context lifecycle: `setup` builds the lit drawing for the open level at the core's tier and compiles its programs;
`draw` recompiles meshes only when the snapshot key (level, dial steps, selectors, tier) changes; `teardown` releases
every buffer and program and drops the drawing; a memory warning (`shedCaches`) drops meshes of other tiers.
Fail-closed: a setup or draw error goes to the shell's failure view (E-11); a GL program failure switches to the
geometry drawing (no probes); an undeclared control is refused before the core; a missing catalog makes `prepare`
throw `r03-g02.catalog`.

CPU renderer isolation: rules and digests never read pixels; probes are colour classes the runner reads at two
backdrop corners (the lit drawing clears to black: `dark`); the open level and the solved state are proven by the
scenario outcome and digests. Numeric stability is the core's (integer steps and ticks; R03-G02-01/02).

## Swift boundary APIs (contracts/api.md has the full list)

- `ArchivedScenarioPlan` — `init?(gameCode:levelPrefix:seeds:)`, static `conditions`, `faultKinds`,
  `acceptanceRows`, `faultCases`, `reachableLevels`, `acceptanceName(_:)`, `faultName(_:)`, `analogLevel(_:)`,
  `condition(_:)`, `archivedLevel(_:)`, `faultKind(_:)`, `faultTicks(_:)`, `faultArchivedLevel(_:)`,
  instance `acceptanceTitle(_:)`, `faultTitle(_:)`.
- `ScenarioScript<Core: ExperienceCore>` — `init(id:core:)`, `core`, `step`, `entries`, `recordsDigests`, `broken`,
  `digest()`, `require(_:)`, `send(_:_:steps:expect:)`, `idleUnchanged(_:)`, `refusedInjection(_:_:steps:)`,
  `expectations(initial:probes:)`, `spec(_:seed:initial:probes:)`.
- `HostedUIView` (`UIViewRepresentable`), `SingleViewHost` (`UIView`, `install(_:cancel:)`, `shown`).
- No GLSL change.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreExperience/ArchivedScenarioPlan.swift          (new, agent A)
Packages/VisualCore/Tests/VisualCoreExperienceTests/ArchivedScenarioPlanTests.swift   (new, agent A)
Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript.swift                (new, agent B)
Packages/VisualCore/Tests/VisualCoreExperienceTests/ScenarioScriptTests.swift         (new, agent B)
Packages/VisualCoreRendering/Sources/VisualCoreUI/HostedUIView.swift                 (new, agent C)
Packages/VisualCoreRendering/Tests/VisualCoreUITests/HostedUIViewTests.swift          (new, agent C)
Packages/ExperiencesRound03/HarmonicHelix/Scene/HarmonicHelixScenarios.swift          (agent D: adoption)
Packages/ExperiencesRound03/HarmonicHelix/Experience/HarmonicHelixPresenter.swift     (agent D: adoption)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkScenarios.swift      (new, agent E)
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkSchemaExample.swift  (new, agent E)
Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkScenarioTests.swift   (new, agent F)
Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkPresenter.swift  (new, agent G)
Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkExperience.swift (new, agent G)
Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkPresenterTests.swift (new, agent H)
Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkFaultTests.swift     (new, agent H)
Packages/ExperiencesRound03/RippleClockwork/scenario-manifest.json                     (generated by lead)
Packages/ExperiencesRound03/Package.swift                                              (lead, if a resource moves)
scripts/check_package_manifest.py                                  (agent I: per-experience table, shader names)
docs/apps/ripple-clockwork/device-rows.json, device-campaign.md    (new, agent I)
Apps/VisualCore/Tests/Unit/RippleClockworkCandidateTests.swift     (new, agent J)
Apps/VisualCore/Tests/UI/RippleClockworkUITests.swift              (new, agent J)
Apps/VisualCore/App/ExperienceRegistry.swift, project.yml          (lead)
Catalog/registrations.json, Catalog/experiences.json               (lead; experiences.json via build_catalog.py)
scripts/release_check.py, scripts/ripple_clockwork_regression.py, scripts/test_scripts.py, scripts/ci_local.py
                                                                   (lead; agents hand test snippets as files)
docs/apps/ripple-clockwork/package-manifest.json, docs/apps/harmonic-helix/package-manifest.json (generated, lead)
docs/api/visualcore-public-api.txt, README.md, Packages/*/README.md, docs/automatedtesting.md    (lead)
```

**Ownership:** one writer per file; at most ten agents. Agents draft in scratchpad copies, never build, commit or run
heavy tests; the lead installs, builds, generates the manifests, runs every check, ticks and commits.

## Compile and test plan

1. Shared host: `swift test --package-path Packages/VisualCore --filter "ArchivedScenarioPlan|ScenarioScript"`, then
   the full VisualCore host run; `check_public_api.py --update` then check; `check_documented_api.py`.
2. Helix adoption: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter HarmonicHelixScenario`, then `git diff
   --exit-code Packages/ExperiencesRound03/HarmonicHelix/scenario-manifest.json` (byte-identical), then the run
   without the switch; Helix package manifest `--write` then check.
3. Ripple host: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter RippleClockworkScenario`, then without; the schema
   example test.
4. Simulator (package): Ripple presenter and fault tests on sim-27.2 then sim-26.5; Helix presenter tests on
   sim-27.2 (adoption); VisualCoreUI `HostedUIViewTests` on sim-27.2.
5. App: `xcodegen generate`; `xcodebuild_app.py --action build-for-testing` on sim-27.2, then `test-without-building`
   chunks `RippleClockworkCandidateTests`, `AppModelTests`, `HarmonicHelixCandidateTests`, `RippleClockworkUITests`.
6. Scripts: `check_package_manifest.py` (both games), `check_device_rows.py --experience r03-g02.ripple-clockwork`,
   `verify_experiences.py --only r03-g02.ripple-clockwork --dry-run`, both regression commands, `test_scripts.py`
   alone, the release-check steps, `ci_local` mirror, the reference regression in two chunks, `validate_autocreator`.

Simulator matrix: iOS 27.2 (`sim-27.2`) for all; iOS 26.5 (`sim-26.5`) for the Ripple package presenter tests and the
regression commands' sim26 parts.

Deterministic fixture format: the VisualCore `ScenarioManifest` (schema 1; `controls`, `experience`, `kind` "game",
`round` 3, `scenarios` [name, seed, entries [steps, action {control, values}, result, digest], expect]), keys
sorted, LF, two-space indent.

Device automation prepared but disabled: the rows name the runner's scenarios and the UA-F13 campaign rows; nothing
runs on a device; every row "pending device campaign".

## Agent split

| Agent | Files | Hands over |
|---|---|---|
| A | `ArchivedScenarioPlan.swift`, its tests | the plan type |
| B | `ScenarioScript.swift`, its tests | the script type |
| C | `HostedUIView.swift` (both UI types), its tests | UI glue |
| D | Helix `HarmonicHelixScenarios.swift`, `HarmonicHelixPresenter.swift` | adoption against contracts/api.md |
| E | `RippleClockworkScenarios.swift`, `RippleClockworkSchemaExample.swift` | builder and example |
| F | `RippleClockworkScenarioTests.swift` | replay twice, counts, size, switch, titles |
| G | `RippleClockworkPresenter.swift`, `RippleClockworkExperience.swift` | presenter and entry point |
| H | `RippleClockworkPresenterTests.swift`, `RippleClockworkFaultTests.swift` | simulator tests |
| I | `check_package_manifest.py`, `device-rows.json`, `device-campaign.md`, test snippet file | script and rows |
| J | `RippleClockworkCandidateTests.swift`, `RippleClockworkUITests.swift` | app tests |

D, E and G write against `contracts/api.md` while A–C write the shared types; the lead installs A–C first.

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on band-5 levels because nested
ripple sheets, gear rings and particle trails at tier 0 exceed the frame budget, and the probe passes anyway.
*Causes guarded against:* meshes rebuilt every frame (the presenter caches by snapshot key, and the sheet is rebuilt
only when its wave changes); shader compile on the first interactive frame (compiled in `setup`); probes that read
the core instead of the frame (they are colour classes the runner reads at pixels; the backdrop is drawn by every
tier); tier ignored (the core's tier is passed to the drawing; R03-G02-09 golden frames exist per tier). *Residual
risk:* real frame pacing on D1–D3, which only rows RC-D2/RC-D3 can measure.

## Complexity Tracking

None: no constitution deviation.
