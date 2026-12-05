# Implementation Plan: R03-G05-10 — Color Alchemy Spires: Implementation lock and device-ready production packaging

**Branch**: `r03-g05-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

Color Alchemy Spires becomes a registered candidate of the one app, ready for its integration gate X-R03-G05, with a
hashed package and a device-row definition. R03-G04-10 (Harmonic Archipelago) is the model and its lifts L1 … L11 are
used unchanged. Before the fifth presenter is written, a read-only comparison of the four earlier presenters,
scenario files and presenter and fault tests (research.md R2) decides what they still each hold as
game-independent code; that is lifted (owner ruling 2026-12-03; Clarifications Q1):

- **Shared (lifts P1 … P8, research.md R2):** in VisualCoreExperienceHost the test kits `ExperienceShellKit`,
  `PresenterChecks`, `FaultChecks` and `ExperiencePortForwarder`; in VisualCoreTestSupport `ArchivedScenarioChecks`;
  in VisualCoreExperience the `ArchivedScenarioGame` defaults with `ScenarioScript.refuseShared`, presenter defaults
  on `PuzzleExperienceCore`, `GuideTutorialSteps`, `PuzzleHintSearch.requestNext` and `CueLog`; in VisualCoreUI
  `PuzzleStatusMirror.fill` and `PuzzleGuideText`. Deferred: the presenter state class and input routing (R2).
- **Adoption:** each earlier game adopts every lift its types fit (Harmonic Helix predates `PuzzleSession`); their
  scenario manifests, probes, identifiers, words, pins and saves stay byte-identical; their package manifests are
  renewed for the edited sources only.
- **Spires (Scene, pure):** `ColorAlchemySpiresScenarios` (the game's `ArchivedScenarioGame` conformance, 141
  scenarios), its backdrop probes and `ColorAlchemySpiresExperienceCore.schemaOneMigrationExample()`.
- **Spires (Experience, iOS):** `ColorAlchemySpiresPresenter` (an `ExperiencePresenter` on the shared pieces) and
  `ColorAlchemySpiresExperience` (id and factory), on the shared `HostedUIView` and `SingleViewHost`.
- **App:** `project.yml` links three more products; `ExperienceRegistry.candidates` holds `colorAlchemySpires`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row.
- **Scripts and docs:** the package-manifest table gains Spires (the device-row check is generic); release-check
  steps `package-manifest-r03-g05` and `device-rows-r03-g05`; `color_alchemy_spires_regression.py` gains `package`;
  `docs/apps/color-alchemy-spires/package-manifest.json`, `device-rows.json`, `device-campaign.md`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library.
- **Primary dependencies:** existing only: VisualCoreExperience (`ExperienceCore`, `ScenarioManifest`,
  `ArchivedScenarioPlan`, `ScenarioScript`, `ArchivedScenarioGame`, `ArchivedScenarioBuilder`, `SchemaOneExample`,
  `BackdropFrameProbes`, `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`), VisualCoreExperienceHost
  (`ExperiencePresenter`, `ExperienceActionPort`, `FrameProbe`), VisualCoreRendering (GL host, `ResourceRegistry`,
  `WarmProgramSet`, `LitEffectSlot`), VisualCoreUI (`HostedUIView`, `SingleViewHost`, `PuzzleStatusMirror`,
  `PuzzlePanelScaffold`).
- **Storage:** `scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; written only with
  `UPDATE_SCENARIO_MANIFEST=1`), `package-manifest.json` (schema 1; only with `--write`), `device-rows.json` (schema 1
  of feature 310).
- **Testing:** Swift Testing on the host (`swift test --package-path Packages/ExperiencesRound03 --filter
  ColorAlchemySpiresScenario`, the earlier games' scenario suites, the lift suites) and on sim-27.2 / sim-26.5
  (`scripts/xcodebuild_package.py`); app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build
  once, then `--only-testing` chunks); `scripts/test_scripts.py` alone.
- **Target platform:** iOS 26+ app; macOS host for the pure targets.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); every run < 540 s; the presenter
  compiles the nine programs in `setup`; teardown leaves zero live GL objects.
- **Memory budget:** the presenter holds one lit drawing (one level, one tier) and the UIKit views; R03-G05-09
  measured 0.17 MB of its 16 MB bound; the presenter test repeats 12 open/close cycles with growth under 2 MiB.
- **Constraints:** no clock, random source, network or purchase code; the candidate stays unavailable; no device
  contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.
- **Scale:** 100 levels, 141 scenarios, 8 device rows, about 110 hashed files.

No NEEDS CLARIFICATION remains (research.md R1 … R9).

## Constitution Check

| Principle | Status |
|---|---|
| I One app | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| II Launch scope, no placeholders | Pass: real scenarios through the real core; the candidate is hidden, not stubbed. |
| III Money | Pass: premium via the shared entitlement gate; no store code in the experience. |
| IV Visuals are code | Pass: the existing GL drawings and pinned programs; screenshots from the renderer. |
| V Implementation before devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Owner-only actions | Pass: signing and device handling written as owner steps; nothing done. |
| IX Evidence | Pass: run-check attestations; named-reason checks for package manifest and device rows. |
| X Completed work stays | Pass: the four earlier manifests, digests, pins, probes and saves byte-identical. |
| XIII Reuse | Pass: R03-G04-10's pieces reused; further repeated code lifted; one table row per script. |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<ColorAlchemySpiresPresenter>
                               │  core: ColorAlchemySpiresExperienceCore (R03-G05-08, CPU truth, schema 2)
                               │  draw(core, tier) ─► ColorAlchemySpiresSceneCompiler ─► ColorAlchemySpiresLitDrawing
                               │                       (ColorAlchemySpiresGeometryDrawing as the fallback)
                               │  shared pieces: lifecycle, warm programs, cache shedding, probes gate, words, panel
                               │  makeControls ─► SwiftUI panel + HostedUIView(SingleViewHost(InputView)) + guide
                               │  pointer ─► ColorAlchemySpiresInteraction ─► port.send(control, values)
                               │  probes(core) ─► BackdropFrameProbes (backdrop points, `dark`)
verify_experiences.py ──► scenario-manifest.json ◄── ColorAlchemySpiresScenarios (moves)
                                                       └─ ArchivedScenarioBuilder<ColorAlchemySpiresScenarios>
check_package_manifest.py ──► package-manifest.json (sha256 of tracked files, 11 shader pins)
check_device_rows.py ──► device-rows.json (pending rows CAS-D1 … CAS-D8)
```

Package dependency graph: Core ← Scene ← Experience (unchanged); Scene → VisualCoreExperience (already); Experience
→ VisualCoreExperienceHost (new edge on the Spires Experience and ExperienceTests targets, as the earlier games
have). No new package. The app target adds `ColorAlchemySpiresCore`, `ColorAlchemySpiresScene`,
`ColorAlchemySpiresExperience`.

Context lifecycle: `setup` warms the nine programs in `ColorAlchemySpiresShaders.programOrder` and builds the lit
drawing for the open level at the core's tier; `draw` recompiles meshes only when the snapshot key (level, stacks,
carry and selection, tier) changes; `teardown` releases every buffer and program and drops the drawing; a memory
warning (`shedCaches`) drops the GPU objects and the cached scenes of other tiers. Fail-closed: a setup or draw error
goes to the shell's failure view (E-11); a GL program failure sets `fallbackReason` and switches to the geometry
drawing (no probes, digest unchanged); an undeclared control is refused before the core; a missing catalog makes
`prepare` throw `r03-g05.catalog`.

CPU renderer isolation: rules and digests never read pixels; probes are colour classes the runner reads at two
backdrop points (the lit drawing clears to black: `dark`); the beam pulse is presentation only and no digest reads
it. Numeric stability is the core's (integer hues in Z_12, integer stacks; R03-G05-01/02).

## Swift boundary APIs (contracts/api.md has the full list)

- R03-G04-10's L1 … L10 with their signatures unchanged; any new lift as research.md R2 and contracts/api.md list it.
- `ColorAlchemySpiresScenarios` (conformance), `ColorAlchemySpiresExperienceCore.schemaOneMigrationExample()`,
  `ColorAlchemySpiresExperience` (`id`, `make(id:storage:reduceMotion:reduceFlashing:)`),
  `ColorAlchemySpiresPresenter`; `ColorAlchemySpiresLitDrawing` conforms to `LitFallbackReporting`.
- No GLSL change.

## Project Structure

```text
Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/ExperienceShellKit.swift, PresenterChecks.swift,
  FaultChecks.swift + tests                                                (wave 1, agent A: P1, P2, P3)
Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks.swift + tests (wave 1, agent B: P4)
Packages/VisualCore/Sources/VisualCoreExperience/ArchivedScenarioBuilder+Puzzle.swift, PuzzleCoreParts+Presenter
  (P6 defaults), GuideTutorialSteps.swift, CueLog.swift + tests            (wave 1, agent C: P5, P6, P7, P8)
Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleStatusMirror+Fill.swift, PuzzleGuideText.swift + tests
                                                                            (wave 1, agent D: P6, P7 UI side)
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresScenarios.swift,
  ColorAlchemySpiresSchemaExample.swift                                     (new, wave 1, agent E)
ColorAlchemySpires/SceneTests/ColorAlchemySpiresScenarioTests.swift        (new, wave 1, agent F)
HarmonicHelix/…, RippleClockwork/…, PrismSymphony/…, HarmonicArchipelago/… presenters, scenario files and
  presenter, fault and scenario tests                                      (wave 2, agents L, M, N, O: one per game)
ColorAlchemySpires/Experience/ColorAlchemySpiresPresenter.swift,
  ColorAlchemySpiresExperience.swift                                        (new, wave 2, agent G)
ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresPresenterTests.swift  (new, wave 3, agent H)
ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresFaultTests.swift      (new, wave 3, agent I)
docs/apps/color-alchemy-spires/device-rows.json, device-campaign.md        (new, wave 1, agent J)
Apps/VisualCore/Tests/Unit/ColorAlchemySpiresCandidateTests.swift,
  Apps/VisualCore/Tests/UI/ColorAlchemySpires/ColorAlchemySpiresUITests.swift (new, wave 3, agent K)
ColorAlchemySpires/scenario-manifest.json                                   (generated by lead)
Packages/ExperiencesRound03/Package.swift, project.yml, Apps/VisualCore/App/ExperienceRegistry.swift (lead)
Catalog/registrations.json, Catalog/experiences.json (via build_catalog.py)  (lead)
scripts/check_package_manifest.py (one row), scripts/release_check.py,
  scripts/color_alchemy_spires_regression.py, scripts/test_scripts.py      (lead)
docs/apps/*/package-manifest.json (generated), docs/api/*, README.md, Packages/*/README.md,
  docs/automatedtesting.md                                                  (lead)
```

Paths `ColorAlchemySpires/…` are under `Packages/ExperiencesRound03/`.

**Ownership:** one writer per file; at most ten agents. Agents draft in `scratchpad/g0510/<letter>/`, never build,
commit or run heavy tests; the lead installs, builds, generates the manifests, runs every check, ticks and commits.

## Compile and test plan

1. Shared (if lifts): the lift suites on the host (pure parts) and on sim-27.2 (GL/UIKit parts); the full VisualCore
   host run; `check_public_api.py --update` then check; `check_documented_api.py`.
2. Adoption: for each adopting game, the presenter suites on sim-27.2 and sim-26.5 pass with the same probes;
   `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter <Game>Scenario` then `git diff --exit-code` on the game's
   `scenario-manifest.json`; its package manifest `--write` then check (only adopted sources change).
3. Spires host: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter ColorAlchemySpiresScenario`, then without; the
   schema example test.
4. Simulator (package): Spires presenter and fault tests on sim-27.2 then sim-26.5.
5. App: `xcodegen generate`; `xcodebuild_app.py --action build-for-testing` on sim-27.2, then `test-without-building`
   chunks `ColorAlchemySpiresCandidateTests`, `AppModelTests`, `ColorAlchemySpiresUITests`.
6. Scripts: `check_package_manifest.py` (five games), `check_device_rows.py --experience
   r03-g05.color-alchemy-spires`, `verify_experiences.py --only r03-g05.color-alchemy-spires --dry-run`, the five
   regression commands, `test_scripts.py` alone, the release-check steps, the CI local mirror, the reference
   regression in two chunks (with a VisualCore lift), `validate_autocreator`.

Simulator matrix: iOS 27.2 (`sim-27.2`) for all; iOS 26.5 (`sim-26.5`) for the package presenter and fault tests of
Spires and the adopting games, and the regression commands' sim26 parts.

Deterministic fixture format: the VisualCore `ScenarioManifest` (schema 1; `controls`, `experience`, `kind` "game",
`round` 3, `scenarios` [name, seed, entries [steps, action {control, values}, result, digest], expect]), keys
sorted, LF, two-space indent.

Device automation prepared but disabled: the rows name the runner's scenarios and the UA-F13 campaign rows; nothing
runs on a device; every row "pending device campaign".

## Agent split

| Wave | Agent | Files | Hands over |
|---|---|---|---|
| 1 | A | P1, P2, P3 and their tests | shell kit, presenter and fault checks |
| 1 | B | P4 and its tests | scenario checks |
| 1 | C | P5, P6 core defaults, P7 tutorial and hint, P8 and tests | pure presenter helpers |
| 1 | D | P6 mirror fill, P7 guide text and tests | UI helpers |
| 1 | E | Spires scenarios and schema example (against contracts/api.md) | the game's moves |
| 1 | F | Spires scenario tests | replay twice, counts, size, titles, example |
| 1 | J | device rows and campaign | rows CAS-D1 … CAS-D8 |
| 2 | L, M, N, O | the Helix, Ripple, Prism, Archipelago adoptions and cleanups | thinner game files |
| 2 | G | Spires presenter and entry point | on the installed lifts |
| 3 | H, I, K | presenter tests, fault tests, app tests | |

At most ten agents at once. The lead installs wave 1 and proves the lifts on host and simulator before wave 2; each
adoption is installed and its manifest, probes and presenter suites proved; the Spires manifest is generated only
after the earlier manifests are proven byte-identical.

## Pre-mortem: Chromatic logic visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on band-5 levels because 36 plinths
of stacked glass discs with a thin-film sheen, beam tubes with a travelling pulse, hue clue variants and the glow
pass at tier 0 exceed the frame budget, and the probe passes anyway. *Causes guarded against:* disc and beam meshes
rebuilt every frame (the presenter caches by snapshot key; the pulse is a uniform, not a remesh); shader compile on
the first interactive frame (all nine programs warmed in `setup`); probes that read the core instead of the frame
(colour classes the runner reads at pixels; the backdrop is cleared by every tier); the tier ignored (the core's
tier is passed to the drawing; R03-G05-09 golden frames exist per tier); a hue clue mistaken for a rule (clues of
R03-G05-07 stay on in the candidate; no digest reads the pulse). *Residual risk:* real frame pacing and thermal state
on D1–D3, which only rows CAS-D2/CAS-D3 can measure.

## Complexity Tracking

None: no constitution deviation.
