# Implementation Plan: R03-G06-10 — Gradient Locksmith: Implementation lock and device-ready production packaging

**Branch**: `r03-g06-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

Gradient Locksmith becomes a registered candidate of the one app, ready for its integration gate X-R03-G06, with a
hashed package and a device-row definition. R03-G04-10's lifts L1 … L11 and R03-G05-10's P1 … P8 are used unchanged.
Before the sixth presenter is written, a read-only comparison of the five earlier presenters, entry points, scenario
files, schema examples and presenter, fault and scenario tests (research.md R2) decides what they still each hold as
game-independent code; that is lifted (owner ruling 2026-12-03; Clarifications):

- **Shared (lifts Q1 … Q8 and S1 … S7, research.md R2):** in VisualCoreExperience `PuzzleTutorialText`,
  `GuideTutorialState`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy`, `index(_:limit:)` and
  `presenterRefusal`, `ScenarioScript.playWitness`, `sendAlternating`, `spendAndFail`, `failByPatterns` and the
  `SchemaOneExampling` defaults; in VisualCoreRendering `LevelSceneCacheSlot`; in VisualCoreUI `PuzzleInputHosting`
  with `SingleViewHost.installInput`, `LevelListView.follow` and `PuzzleGuideWiring.wire`; in VisualCoreExperienceHost
  the test kits `ExperienceShellKit.win` / `curriculumEntry`, `PresenterChecks.forcedLitFallback` and
  `FaultChecks.keyboardHandoff`. Deferred: the lit-frame scaffolding, the presenter state class, Q3 for Helix and
  Ripple, Q6 for Ripple and Prism, the per-game key tables (R2).
- **Adoption:** each earlier game adopts every lift its types fit; Color Alchemy Spires also adopts R03-G05-10's own
  P4/P5 it re-declared. Scenario manifests, probes, identifiers, words, pins, saves and test names stay
  byte-identical; package manifests are renewed for the edited sources only.
- **Locksmith (Scene, pure):** `GradientLocksmithScenarios` (the game's `ArchivedScenarioGame` conformance, 141
  scenarios), its backdrop probes and the schema-one example through `SchemaOneExampling`.
- **Locksmith (Experience, iOS):** `GradientLocksmithPresenter` (an `ExperiencePresenter` on the shared pieces) and
  `GradientLocksmithExperience` (id and factory), on the shared `HostedUIView` and `SingleViewHost`.
- **App:** `project.yml` links three more products; `ExperienceRegistry.candidates` holds `gradientLocksmith`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row.
- **Scripts and docs:** the package-manifest table gains Locksmith (the device-row check is generic); release-check
  steps `package-manifest-r03-g06` and `device-rows-r03-g06`; `gradient_locksmith_regression.py` gains `package`;
  `docs/apps/gradient-locksmith/package-manifest.json`, `device-rows.json`, `device-campaign.md`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library.
- **Primary dependencies:** existing only: VisualCoreExperience (`ExperienceCore`, `ScenarioManifest`,
  `ArchivedScenarioPlan`, `ScenarioScript`, `ArchivedScenarioGame`, `ArchivedScenarioMoving`, `SchemaOneExample`,
  `BackdropFrameProbes`, `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`, `GuideTutorialSteps`),
  VisualCoreExperienceHost (`ExperiencePresenter`, `ExperienceActionPort`, `FrameProbe`, `ExperienceShellKit`,
  `PresenterChecks`, `FaultChecks`), VisualCoreRendering (GL host, `ResourceRegistry`, `WarmProgramSet`,
  `LitEffectSlot`), VisualCoreUI (`HostedUIView`, `SingleViewHost`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`,
  `PuzzleGuideText`, `LevelListView`), VisualCoreScenes (`SceneInteractionView`).
- **Storage:** `scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; written only with
  `UPDATE_SCENARIO_MANIFEST=1`), `package-manifest.json` (schema 1; only with `--write`), `device-rows.json` (schema 1
  of feature 310).
- **Testing:** Swift Testing on the host (`swift test --package-path Packages/ExperiencesRound03 --filter
  GradientLocksmithScenario`, the earlier games' scenario suites, the lift suites) and on sim-27.2 / sim-26.5
  (`scripts/xcodebuild_package.py`); app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build
  once, then `--only-testing` chunks); `scripts/test_scripts.py` alone.
- **Target platform:** iOS 26+ app; macOS host for the pure targets.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); every run < 540 s; the presenter
  compiles the twelve programs in `setup`; teardown leaves zero live GL objects.
- **Memory budget:** the presenter holds one lit drawing (one level, one tier) and the UIKit views; the R03-G06-09
  isolated footprint bound of 16 MB stands; the presenter test repeats 12 open/close cycles with growth under 2 MiB.
- **Constraints:** no clock, random source, network or purchase code; the candidate stays unavailable; no device
  contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.
- **Scale:** 100 levels, 2 … 6 wheels of 3 … 12 sectors, 141 scenarios, 8 device rows, about 110 hashed files.

No NEEDS CLARIFICATION remains (research.md R1 … R9).

## Constitution Check

| Principle | Status |
|---|---|
| I One app | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| II Launch scope, no placeholders | Pass: real scenarios through the real core; the candidate is hidden, not stubbed. |
| III Money | Pass: premium via the shared entitlement gate; no store code in the experience. |
| IV Visuals are code | Pass: the existing GL drawings and 14 pinned sources; screenshots from the renderer. |
| V Implementation before devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Owner-only actions | Pass: signing and device handling written as owner steps; nothing done. |
| IX Evidence | Pass: run-check attestations; named-reason checks for package manifest and device rows. |
| X Completed work stays | Pass: the five earlier manifests, digests, pins, probes, saves and test names byte-identical. |
| XIII Reuse | Pass: earlier lifts reused; Q1 … Q8, S1 … S7 lifted; one table row per script. |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<GradientLocksmithPresenter>
                               │  core: GradientLocksmithExperienceCore (R03-G06-08, CPU truth, schema 2)
                               │  draw(core, tier) ─► GradientLocksmithSceneCompiler ─► GradientLocksmithLitDrawing
                               │                       (the geometry drawing as the fallback)
                               │  shared pieces: lifecycle, warm programs, cache slot, probes gate, words, panel,
                               │                 guide state and wiring, messenger, refusal copy
                               │  makeControls ─► SwiftUI panel + HostedUIView(SingleViewHost.installInput(InputView))
                               │  pointer ─► GradientLocksmithInteraction ─► PuzzleMessenger.sendMoves ─► port.send
                               │  probes(core) ─► BackdropFrameProbes (backdrop points, `dark`)
verify_experiences.py ──► scenario-manifest.json ◄── GradientLocksmithScenarios (moves)
                                                       └─ ArchivedScenarioBuilder<GradientLocksmithScenarios>
check_package_manifest.py ──► package-manifest.json (sha256 of tracked files, 14 shader pins)
check_device_rows.py ──► device-rows.json (pending rows GL-D1 … GL-D8)
```

Package dependency graph: Core ← Scene ← Experience (unchanged); Scene → VisualCoreExperience (already); Experience
→ VisualCoreExperienceHost (new edge on the Locksmith Experience and ExperienceTests targets, as the earlier games
have). No new package. The app target adds `GradientLocksmithCore`, `GradientLocksmithScene`,
`GradientLocksmithExperience`.

Context lifecycle: `setup` warms the twelve programs in `GradientLocksmithShaders.programOrder` and builds the lit
drawing for the open level at the core's tier; `draw` recompiles meshes only when the snapshot key (level, wheel
offsets, selection, pending turn, highlight, tier) changes; `teardown` releases every buffer and program and drops
the drawing; a memory warning (`shedCaches`) drops the GPU objects and the cached scene through
`LevelSceneCacheSlot.drop()`. Fail-closed: a setup or draw error goes to the shell's failure view (E-11); a GL program
failure sets `fallbackReason` and switches to the geometry drawing (no probes, digest unchanged); an undeclared
control is refused before the core; a missing catalog makes `prepare` throw `r03-g06.catalog`.

CPU renderer isolation: rules and digests never read pixels; probes are colour classes the runner reads at two
backdrop points (the lit drawing clears to black and draws the backdrop program: `dark`); the ring glow and the
thin-film sheen are presentation only and no digest reads them. Numeric stability is the core's (integer hues in
Z_12, integer wheel offsets; R03-G06-01/02).

## Swift boundary APIs (contracts/api.md has the full list)

- R03-G04-10's L1 … L11 and R03-G05-10's P1 … P8 with their signatures unchanged; Q1 … Q8 and S1 … S7 as
  contracts/api.md lists them; `exampleExperienceID` becomes public (an addition).
- `GradientLocksmithScenarios` (conformance), `GradientLocksmithExperienceCore: SchemaOneExampling`,
  `GradientLocksmithExperience` (`id`, `make(id:storage:reduceMotion:reduceFlashing:)`),
  `GradientLocksmithPresenter`; `GradientLocksmithLitDrawing` conforms to `LitFallbackReporting`.
- No GLSL change.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreExperience/PuzzleTutorialText.swift, GuideTutorialState.swift,
  PuzzleMessenger.swift, PuzzleCoreParts+Refusal.swift + tests            (wave 1, agent B: Q1 pure, Q4, Q5, Q6)
Packages/VisualCoreRendering/Sources/VisualCoreUI/LevelListView+Follow.swift, PuzzleGuideWiring.swift,
  PuzzleInputHosting.swift + tests                                         (wave 1, agent A: Q3, Q7, Q8)
Packages/VisualCoreRendering/Sources/VisualCoreRendering/LevelSceneCacheSlot.swift + tests (wave 1, agent A: Q2)
Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/ExperienceShellKit+Win.swift,
  PresenterChecks+Fallback.swift, FaultChecks+Keyboard.swift + tests       (wave 1, agent C: S5, S6, S7)
Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Witness.swift, SchemaOneExampling.swift + tests
                                                                            (wave 1, agent D: S1 … S4)
Packages/ExperiencesRound03/GradientLocksmith/Scene/GradientLocksmithScenarios.swift,
  GradientLocksmithSchemaExample.swift                                      (new, wave 1, agent E)
GradientLocksmith/SceneTests/GradientLocksmithScenarioTests.swift          (new, wave 1, agent F)
docs/apps/gradient-locksmith/device-rows.json, device-campaign.md           (new, wave 1, agent J)
HarmonicHelix/…, RippleClockwork/…, PrismSymphony/…, HarmonicArchipelago/…, ColorAlchemySpires/… presenters,
  scenario files, schema examples and presenter, fault and scenario tests (wave 2, agents L, M, N, O, P: one per game)
GradientLocksmith/Experience/GradientLocksmithPresenter.swift,
  GradientLocksmithExperience.swift                                         (new, wave 2, agent G)
GradientLocksmith/ExperienceTests/GradientLocksmithPresenterTests.swift    (new, wave 3, agent H)
GradientLocksmith/ExperienceTests/GradientLocksmithFaultTests.swift        (new, wave 3, agent I)
Apps/VisualCore/Tests/Unit/GradientLocksmithCandidateTests.swift,
  Apps/VisualCore/Tests/UI/GradientLocksmith/GradientLocksmithUITests.swift (new, wave 3, agent K)
GradientLocksmith/scenario-manifest.json                                    (generated by lead)
Packages/ExperiencesRound03/Package.swift, project.yml, Apps/VisualCore/App/ExperienceRegistry.swift (lead)
Catalog/registrations.json, Catalog/experiences.json (via build_catalog.py)  (lead)
scripts/check_package_manifest.py (one row), scripts/release_check.py,
  scripts/gradient_locksmith_regression.py, scripts/test_scripts.py        (lead)
docs/apps/*/package-manifest.json (generated), docs/api/*, README.md, Packages/*/README.md,
  docs/automatedtesting.md                                                  (lead)
```

Paths `GradientLocksmith/…` and the earlier games' folders are under `Packages/ExperiencesRound03/` (Helix, Ripple,
Prism and Archipelago where their packages place them). File names of the lifts are proposals; the implementing
agent may fold an extension into an existing shared file it alone owns.

**Ownership:** one writer per file; at most ten agents. Agents draft in `scratchpad/g0610/<letter>/`, never build,
commit or run heavy tests; the lead installs, builds, generates the manifests, runs every check, ticks and commits.

## Compile and test plan

1. Shared: the lift suites on the host (pure parts) and on sim-27.2 (GL/UIKit parts); the full VisualCore host run;
   `check_public_api.py --update` then check; `check_documented_api.py`.
2. Adoption: for each adopting game, the presenter and fault suites on sim-27.2 and sim-26.5 pass with the same
   probes; `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter <Game>Scenario` then `git diff --exit-code` on the
   game's `scenario-manifest.json`; its package manifest `--write` then check (only adopted sources change).
3. Locksmith host: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter GradientLocksmithScenario`, then without; the
   schema example test.
4. Simulator (package): Locksmith presenter and fault tests on sim-27.2 then sim-26.5.
5. App: `xcodegen generate`; `xcodebuild_app.py --action build-for-testing` on sim-27.2, then `test-without-building`
   chunks `GradientLocksmithCandidateTests`, `AppModelTests`, `GradientLocksmithUITests` (a new, unique chunk key).
6. Scripts: `check_package_manifest.py` (six games), `check_device_rows.py --experience
   r03-g06.gradient-locksmith`, `verify_experiences.py --only r03-g06.gradient-locksmith --dry-run`, the six
   regression commands, `test_scripts.py` alone, the release-check steps, the CI local mirror (halves a and b), the
   reference regression in two chunks, `validate_autocreator`, then `build_catalog.py --check` last.

Simulator matrix: iOS 27.2 (`sim-27.2`) for all; iOS 26.5 (`sim-26.5`) for the package presenter and fault tests of
Locksmith and the adopting games, and the regression commands' sim26 parts.

Deterministic fixture format: the VisualCore `ScenarioManifest` (schema 1; `controls`, `experience`, `kind` "game",
`round` 3, `scenarios` [name, seed, entries [steps, action {control, values}, result, digest], expect]), keys
sorted, LF, two-space indent.

Device automation prepared but disabled: the rows name the runner's scenarios and the UA-F13 campaign rows; nothing
runs on a device; every row "pending device campaign".

## Agent split

| Wave | Agent | Files | Hands over |
|---|---|---|---|
| 1 | A | Q2, Q3, Q7, Q8 and their tests | cache slot, input hosting, list follow, guide wiring |
| 1 | B | Q1, Q4, Q5, Q6 and their tests | tutorial text and state, messenger, refusal copy, index |
| 1 | C | S5, S6, S7 and their tests | shell-kit win, forced fallback, keyboard handoff |
| 1 | D | S1, S2, S3, S4 and their tests | witness, alternating, spend, pattern scripts; schema protocol |
| 1 | E | Locksmith scenarios and schema example (against contracts/api.md) | the game's moves |
| 1 | F | Locksmith scenario tests | replay twice, counts, size, titles, example |
| 1 | J | device rows and campaign | rows GL-D1 … GL-D8 |
| 2 | L, M, N, O, P | the Helix, Ripple, Prism, Archipelago, Spires adoptions and cleanups | thinner game files |
| 2 | G | Locksmith presenter and entry point | on the installed lifts |
| 3 | H, I, K | presenter tests, fault tests, app tests | |

At most ten agents at once (wave 1 seven, wave 2 six). The lead installs wave 1 and proves the lifts on host and
simulator before wave 2; each adoption is installed and its manifest, probes and presenter suites proved; the
Locksmith manifest is generated only after the earlier manifests are proven byte-identical.

## Pre-mortem: Chromatic logic visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on band-5 levels because six glass
wheels of up to twelve sectors with a thin-film sheen, the pin rings' emissive glow, the highlight and clue variants
and twelve programs at tier 0 exceed the frame budget, and the probe passes anyway. *Causes guarded against:* wheel
and ring meshes rebuilt every frame (the presenter caches by snapshot key; a turn's animation is a uniform, not a
remesh); shader compile on the first interactive frame (all twelve programs warmed in `setup`); probes that read the
core instead of the frame (colour classes the runner reads at pixels; the backdrop program draws at every tier);
the tier ignored (the core's tier is passed to the drawing; R03-G06-09 golden frames exist per tier); a highlight or
clue mistaken for a rule (clues stay on in the candidate; no digest reads the glow or sheen). *Residual risk:* real
frame pacing and thermal state on D1–D3, which only rows GL-D2/GL-D3 can measure.

## Complexity Tracking

None: no constitution deviation.
