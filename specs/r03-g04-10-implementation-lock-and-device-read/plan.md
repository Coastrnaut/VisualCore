# Implementation Plan: R03-G04-10 — Harmonic Archipelago: Implementation lock and device-ready production packaging

**Branch**: `r03-g04-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

Harmonic Archipelago becomes a registered candidate of the one app, ready for its integration gate X-R03-G04, with a
hashed package and a device-row definition. R03-G03-10 (Prism Symphony) is the model. Before the fourth presenter is
written, what the three earlier presenters, entry points and script tests hold as game-independent code is lifted
(owner ruling 2026-12-03; Clarifications Q1; research.md R2):

- **Shared (lifts L1 … L11, research.md R2):** in VisualCoreExperience `SchemaOneExample`, default members of
  `ArchivedScenarioGame`, `BackdropFrameProbes`, `TierSnapshotCache`, the `PuzzleCoreParts` helpers and
  `PuzzleSummaryText`; in VisualCoreRendering `WarmProgramSet`, `LitEffectSlot` and `LitFallbackReporting`; in
  VisualCoreUI `PuzzleStatusMirror` and `PuzzlePanelScaffold`; in the script tests the `RoundThreePackagingChecks`
  mixin.
- **Adoption:** Ripple Clockwork and Prism Symphony adopt all of them; Harmonic Helix (pre-`PuzzleSession`) adopts
  L1, L2, L3, L7, L10, L11 and L4/L8 where its types fit. Their scenario manifests, probes, identifiers, words, pins
  and saves stay byte-identical; their package manifests are renewed for the edited sources only.

- **Archipelago (Scene, pure):** `HarmonicArchipelagoScenarios` (the game's `ArchivedScenarioGame` conformance, 141
  scenarios), `HarmonicArchipelagoFrameProbes` and `HarmonicArchipelagoExperienceCore.schemaOneMigrationExample()`.
- **Archipelago (Experience, iOS):** `HarmonicArchipelagoPresenter` (an `ExperiencePresenter` on the lifted pieces)
  and `HarmonicArchipelagoExperience` (id and factory), on the shared `HostedUIView` and `SingleViewHost`.
- **App:** `project.yml` links three more products; `ExperienceRegistry.candidates` holds `harmonicArchipelago`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row.
- **Scripts and docs:** the package-manifest table gains Archipelago (the device-row check is generic); release-check
  steps `package-manifest-r03-g04` and `device-rows-r03-g04`; `harmonic_archipelago_regression.py` gains `package`;
  `docs/apps/harmonic-archipelago/package-manifest.json`, `device-rows.json`, `device-campaign.md`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library.
- **Primary dependencies:** existing only: VisualCoreExperience (`ExperienceCore`, `ScenarioManifest`,
  `ArchivedScenarioPlan`, `ScenarioScript`, `ArchivedScenarioGame`, `ArchivedScenarioBuilder`),
  VisualCoreExperienceHost (`ExperiencePresenter`, `ExperienceActionPort`, `FrameProbe`), VisualCoreRendering (GL
  host, `ResourceRegistry`), VisualCoreUI (`HostedUIView`, `SingleViewHost`, `PuzzlePanelRow`, `PuzzlePanelButton`).
- **Storage:** `scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; written only with
  `UPDATE_SCENARIO_MANIFEST=1`), `package-manifest.json` (schema 1; only with `--write`), `device-rows.json` (schema 1
  of feature 310).
- **Testing:** Swift Testing on the host (`swift test --package-path Packages/VisualCore --filter <lift suites>`,
  `swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicArchipelagoScenario|PrismSymphonyScenario|
  RippleClockworkScenario|HarmonicHelixScenario"`) and on sim-27.2 / sim-26.5 (`scripts/xcodebuild_package.py`);
  app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build once, then `--only-testing` chunks);
  `scripts/test_scripts.py` alone.
- **Target platform:** iOS 26+ app; macOS host for the pure targets.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); every run < 540 s; the presenter compiles
  the five programs in `setup`; teardown leaves zero live GL objects.
- **Memory budget:** the presenter holds one lit drawing (one level, one tier) and the UIKit views; R03-G04-09
  measured 0.19 MB of its 16 MB bound; the presenter test repeats 12 open/close cycles with growth under 2 MiB.
- **Constraints:** no clock, random source, network or purchase code; the candidate stays unavailable; no device
  contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.
- **Scale:** 100 levels, 141 scenarios, 8 device rows, about 100 hashed files.

No NEEDS CLARIFICATION remains (research.md R1 … R9).

## Constitution Check

| Principle | Status |
|---|---|
| I One app | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| II Launch scope, no placeholders | Pass: real scenarios through the real core; the candidate is hidden, not stubbed. |
| III Money | Pass: premium via the shared entitlement gate; no store code in the experience. |
| IV Visuals are code | Pass: the existing GL drawings and five pinned programs; screenshots from the renderer. |
| V Implementation before devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Owner-only actions | Pass: signing and device handling written as owner steps; nothing done. |
| IX Evidence | Pass: run-check attestations; named-reason checks for package manifest and device rows. |
| X Completed work stays | Pass: the three earlier manifests, digests, pins, probes and saves byte-identical. |
| XIII Reuse | Pass: the presenter pieces lifted into the shared packages; one table row per script. |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<HarmonicArchipelagoPresenter>
                               │  core: HarmonicArchipelagoExperienceCore (R03-G04-08, CPU truth, digest v2)
                               │  draw(core, tier) ─► HarmonicArchipelagoSceneCompiler ─► HarmonicArchipelagoLitDrawing
                               │                       (HarmonicArchipelagoGeometryDrawing as the fallback)
                               │  lifted pieces (research R2): lifecycle, warm programs, cache shedding, probes gate,
                               │                       words, panel scaffolding, entry factory
                               │  makeControls ─► SwiftUI panel + HostedUIView(SingleViewHost(InputView)) + guide
                               │  pointer ─► HarmonicArchipelagoInteraction ─► port.send(control, values)
                               │  probes(core) ─► HarmonicArchipelagoFrameProbes (backdrop points, `dark`)
verify_experiences.py ──► scenario-manifest.json ◄── HarmonicArchipelagoScenarios (moves)
                                                       └─ ArchivedScenarioBuilder<HarmonicArchipelagoScenarios>
check_package_manifest.py ──► package-manifest.json (sha256 of tracked files, 5 shader pins)
check_device_rows.py ──► device-rows.json (pending rows HA-D1 … HA-D8)
```

Package dependency graph: Core ← Scene ← Experience (unchanged); Scene → VisualCoreExperience (already); Experience →
VisualCoreExperienceHost (new edge on the Archipelago Experience and ExperienceTests targets, as Prism's have). No
new package. The app target adds `HarmonicArchipelagoCore`, `HarmonicArchipelagoScene`,
`HarmonicArchipelagoExperience`.

Context lifecycle: `setup` warms the five programs and builds the lit drawing for the open level at the core's tier;
`draw` recompiles meshes only when the snapshot key (level, island settings, selection, tier) changes; `teardown`
releases every buffer and program and drops the drawing; a memory warning (`shedCaches`) drops the GPU objects and
the cached scenes of other tiers. Fail-closed: a setup or draw error goes to the shell's failure view (E-11); a GL
program failure sets `fallbackReason` and switches to the geometry drawing (no probes, digest unchanged); an
undeclared control is refused before the core; a missing catalog makes `prepare` throw `r03-g04.catalog`.

CPU renderer isolation: rules and digests never read pixels; probes are colour classes the runner reads at two
backdrop points (the lit drawing clears to black: `dark`); the membranes' drift and beat are presentation only and
no digest reads them. Numeric stability is the core's (integer modes and phase steps, quantized ratios; R03-G04-01/02).

## Swift boundary APIs (contracts/api.md has the full list)

- L1 `SchemaOneExample.migrationExample<Core: ExperienceCore>(experienceID:payload:seed:) -> MigrationExample?`.
- L2 `extension ArchivedScenarioGame` defaults (`scenarios()`, `manifest(for:)`, `open`, `reach`, `watch`) and
  requirements `levelID(number:) -> String`, `keptActionCount(level:) -> Int`; `ScenarioScript.refuse(_:_:)`.
- L3 `BackdropFrameProbes(topLeft:bottomLeft:class:)` → `probes: [String: String]`, `frameProbes: [FrameProbe]`
  (the `FrameProbe` part in VisualCoreExperienceHost).
- L4 `TierSnapshotCache<Key: Hashable, Value>`; L5 `PuzzleCoreParts` helpers, `PuzzleInputSource`, `PuzzleHintKey`,
  `GuideComfort.init(settings:reduceMotion:reduceFlashing:system:)`; L6 `PuzzleSummaryText.compose(…)`.
- L7 `WarmProgramSet`; L8 `LitFallbackReporting`, `LitEffectSlot<Lit>`; L9 `PuzzleStatusMirror`; L10
  `PuzzlePanelScaffold<Rows: View>`.
- Fail-closed: L1 returns nil for a payload that does not migrate; L2's defaults return nil for another id or a
  broken invariant; L7 reports the first failing program by name and the slot falls back; L8's probes gate returns
  no probe before a lit frame or during the fallback.

- `HarmonicArchipelagoScenarios` (conformance), `HarmonicArchipelagoFrameProbes`,
  `HarmonicArchipelagoExperienceCore.schemaOneMigrationExample()`, `HarmonicArchipelagoExperience` (`id`,
  `make(id:storage:reduceMotion:reduceFlashing:)`), `HarmonicArchipelagoPresenter`.
- No GLSL change.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreExperience/SchemaOneExample.swift, ArchivedScenarioBuilder.swift (defaults),
  BackdropFrameProbes.swift + tests                                         (agent A: L1, L2, L3)
Packages/VisualCore/Sources/VisualCoreExperience/TierSnapshotCache.swift, PuzzleCoreParts+Presenter.swift,
  PuzzleSummaryText.swift + tests                                           (agent B: L4, L5, L6)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/WarmProgramSet.swift, LitEffectSlot.swift + tests
                                                                            (agent C: L7, L8)
Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleStatusMirror.swift, PuzzlePanelScaffold.swift + tests
                                                                            (agent D: L9, L10)
scripts/test_scripts.py (L11 mixin and the four game classes)               (lead)
HarmonicHelix/{Experience/HarmonicHelixPresenter.swift, Scene/HarmonicHelixScenarios.swift,
  Scene/HarmonicHelixSchemaExample.swift}                                   (agent E: Helix adoption)
RippleClockwork/{…Presenter.swift, …Scenarios.swift, …SchemaExample.swift}  (agent F: Ripple adoption)
PrismSymphony/{…Presenter.swift, …Scenarios.swift, …SchemaExample.swift}    (agent G: Prism adoption)
HarmonicArchipelago/Scene/HarmonicArchipelagoScenarios.swift, HarmonicArchipelagoSchemaExample.swift (new, agent H)
HarmonicArchipelago/Experience/HarmonicArchipelagoPresenter.swift, HarmonicArchipelagoExperience.swift (new, agent I)
HarmonicArchipelago/SceneTests/HarmonicArchipelagoScenarioTests.swift       (new, agent J)
HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoPresenterTests.swift (new, agent K, wave 3)
HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoFaultTests.swift     (new, agent L, wave 3)
docs/apps/harmonic-archipelago/device-rows.json, device-campaign.md; scripts/check_package_manifest.py (one row)
                                                                            (agent M, wave 3)
Apps/VisualCore/Tests/Unit/HarmonicArchipelagoCandidateTests.swift,
Apps/VisualCore/Tests/UI/HarmonicArchipelago/HarmonicArchipelagoUITests.swift (new, agent N, wave 3)
HarmonicArchipelago/scenario-manifest.json                                  (generated by lead)
Packages/ExperiencesRound03/Package.swift, project.yml, Apps/VisualCore/App/ExperienceRegistry.swift (lead)
Catalog/registrations.json, Catalog/experiences.json (via build_catalog.py)  (lead)
scripts/release_check.py, scripts/harmonic_archipelago_regression.py        (lead)
docs/apps/*/package-manifest.json (generated), docs/api/*, README.md, Packages/*/README.md,
  docs/automatedtesting.md                                                  (lead)
```

Paths `HarmonicHelix/…`, `RippleClockwork/…`, `PrismSymphony/…`, `HarmonicArchipelago/…` are under
`Packages/ExperiencesRound03/`.

**Ownership:** one writer per file; at most ten agents. Agents draft in `scratchpad/r03-g04-10/<letter>/`, never
build, commit or run heavy tests; the lead installs, builds, generates the manifests, runs every check, ticks and
commits.

## Compile and test plan

1. Shared: the lift suites on the host (pure parts) and on sim-27.2 (GL/UIKit parts); the full VisualCore host run;
   `check_public_api.py --update` then check; `check_documented_api.py`.
2. Adoption: for each of Helix, Ripple and Prism, the presenter suites on sim-27.2 and sim-26.5 pass with the same
   probes; `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter <Game>Scenario` then `git diff --exit-code` on the
   game's `scenario-manifest.json`; the three package manifests `--write` then check (only adopted sources change).
3. Archipelago host: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter HarmonicArchipelagoScenario`, then without;
   the schema example test.
4. Simulator (package): Archipelago presenter and fault tests on sim-27.2 then sim-26.5.
5. App: `xcodegen generate`; `xcodebuild_app.py --action build-for-testing` on sim-27.2, then `test-without-building`
   chunks `HarmonicArchipelagoCandidateTests`, `AppModelTests`, `HarmonicArchipelagoUITests`.
6. Scripts: `check_package_manifest.py` (four games), `check_device_rows.py --experience
   r03-g04.harmonic-archipelago`, `verify_experiences.py --only r03-g04.harmonic-archipelago --dry-run`, the four
   regression commands, `test_scripts.py` alone, the release-check steps, the CI local mirror, the reference
   regression in two chunks, `validate_autocreator`.

Simulator matrix: iOS 27.2 (`sim-27.2`) for all; iOS 26.5 (`sim-26.5`) for the package presenter and fault tests of
Archipelago and the three adopting games, and the regression commands' sim26 parts.

Deterministic fixture format: the VisualCore `ScenarioManifest` (schema 1; `controls`, `experience`, `kind` "game",
`round` 3, `scenarios` [name, seed, entries [steps, action {control, values}, result, digest], expect]), keys
sorted, LF, two-space indent.

Device automation prepared but disabled: the rows name the runner's scenarios and the UA-F13 campaign rows; nothing
runs on a device; every row "pending device campaign".

## Agent split

| Wave | Agent | Files | Hands over |
|---|---|---|---|
| 1 | A | L1, L2, L3 and their tests | schema example, scenario defaults, backdrop probes |
| 1 | B | L4, L5, L6 and their tests | snapshot cache, core-part helpers, summary text |
| 1 | C | L7, L8 and their tests | warm programs, lit effect slot |
| 1 | D | L9, L10 and their tests | status mirror, panel scaffold |
| 1 | H | Archipelago scenarios, probes, schema example (against contracts/api.md) | the game's moves |
| 1 | J | Archipelago scenario tests | replay twice, counts, size, titles, example |
| 2 | E, F, G | the Helix, Ripple, Prism adoptions | thinner game files |
| 2 | I | Archipelago presenter and entry point | on the installed lifts |
| 3 | K, L, M, N | presenter tests, fault tests, rows and table row, app tests | |

At most ten agents at once. The lead installs wave 1 (lifts) and proves them on host and simulator before wave 2;
each adoption is installed alone and its manifest, probes and presenter suites proved before the next; the
Archipelago manifest is generated only after the three earlier manifests are proven byte-identical.

## Pre-mortem: Wave mathematics visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on band-5 levels because eight
islands, their membranes as dense interference heightfields, stepping stones and storm volumes at tier 0 exceed the
frame budget, and the probe passes anyway. *Causes guarded against:* membrane meshes rebuilt every frame (the
presenter caches by snapshot key; the drift is a uniform, not a remesh); shader compile on the first interactive
frame (warmed in `setup`); probes that read the core instead of the frame (colour classes the runner reads at pixels;
the backdrop is cleared by every tier); the tier ignored (the core's tier is passed to the drawing; R03-G04-09 golden
frames exist per tier); beat shimmer mistaken for a rule (clues of R03-G04-07 stay on in the candidate; no digest
reads the beat). *Residual risk:* real frame pacing and thermal state on D1–D3, which only rows HA-D2/HA-D3 can
measure.

## Complexity Tracking

None: no constitution deviation.
