# Implementation Plan: R03-G07-10 — Bessel Fountain: Implementation lock and device-ready production packaging

**Branch**: `r03-g07-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

Bessel Fountain becomes a registered candidate of the one app, ready for its integration gate X-R03-G07, with a
hashed package and a device-row definition. The lifts of R03-G04-10 (L1 … L11), R03-G05-10 (P1 … P8) and R03-G06-10
(Q1 … Q8, S1 … S7) are used unchanged. Before the seventh presenter is written, a read-only comparison of the six
earlier presenters, entry points, scenario files, schema examples and presenter, fault and scenario tests
(research.md R2) decides what they still each hold as game-independent code (owner ruling 2026-12-03;
Clarifications):

- **Shared:** B1 … B3 of research.md R2: in VisualCoreRendering the `LitEffectSlot` frame steps (B1); in
  VisualCoreExperience `ScenarioScript.failOnFirstUnsolvedPair`, `sweepFirstPair` (B2) and `orderedIfLegal` (B3).
- **Adoption:** Gradient Locksmith and Color Alchemy Spires adopt B1, B2 and B3, Harmonic Archipelago B1, Prism
  Symphony B1's steps 3 … 6. Scenario manifests, probes, identifiers, words, pins, saves and test names stay
  byte-identical; package manifests are renewed for the edited sources only.
- **Fountain (Scene, pure):** `BesselFountainScenarios` (an `ArchivedScenarioMoving` conformance, 141 scenarios),
  `BesselFountainFrameProbes` (backdrop points) and the schema-one example through `SchemaOneExampling`.
- **Fountain (Experience, iOS):** `BesselFountainPresenter` (an `ExperiencePresenter` on the shared pieces) and
  `BesselFountainExperience` (id and factory), on the shared `HostedUIView` and `SingleViewHost`;
  `BesselFountainLitDrawing: LitFallbackReporting`; `BesselFountainInputView: PuzzleInputHosting`.
- **App:** `project.yml` links three more products; `ExperienceRegistry.candidates` holds `besselFountain`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row.
- **Scripts and docs:** the package-manifest table gains the Fountain row and `PIN_ENTRY` accepts a `.` in a pin name
  (the Fountain's pins are keyed by file name; research R5); the device-row check is generic; release-check steps
  `package-manifest-r03-g07` and `device-rows-r03-g07`; `bessel_fountain_regression.py` gains `package`;
  `docs/apps/bessel-fountain/package-manifest.json`, `device-rows.json`, `device-campaign.md`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library.
- **Primary dependencies:** existing only: VisualCoreExperience (`ExperienceCore`, `ScenarioManifest`,
  `ArchivedScenarioPlan`, `ScenarioScript`, `ArchivedScenarioMoving`, `ArchivedScenarioMoves`, `SchemaOneExampling`,
  `BackdropFrameProbes`, `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`, `PuzzleTutorialText`,
  `GuideTutorialState`), VisualCoreExperienceHost (`ExperiencePresenter`, `ExperienceActionPort`, `FrameProbe`,
  `PuzzleMessenger`, `ExperienceShellKit`, `PresenterChecks`, `FaultChecks`), VisualCoreRendering (GL host,
  `ResourceRegistry`, `WarmProgramSet`, `LitEffectSlot`, `LevelSceneCacheSlot`), VisualCoreUI (`HostedUIView`,
  `SingleViewHost`, `PuzzleInputHosting`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleGuideText`,
  `PuzzleGuideWiring`, `LevelListView`), VisualCoreScenes (`SceneInteractionView`).
- **Storage:** `scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; written only with
  `UPDATE_SCENARIO_MANIFEST=1`), `package-manifest.json` (schema 1; only with `--write`), `device-rows.json` (schema 1
  of feature 310).
- **Testing:** Swift Testing on the host (`swift test --package-path Packages/ExperiencesRound03 --filter
  BesselFountainScenario`, the six earlier games' scenario suites) and on sim-27.2 / sim-26.5
  (`scripts/xcodebuild_package.py`); app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build
  once, then `--only-testing` chunks); `scripts/test_scripts.py` alone.
- **Target platform:** iOS 26+ app; macOS host for the pure targets.
- **Performance goals:** each host test < 10 s locally (not asserted on CI); every run < 540 s; the presenter
  compiles the fourteen programs of `BesselFountainShaders.programOrder` in `setup`; teardown leaves zero live GL
  objects.
- **Memory budget:** the presenter holds one lit drawing (one level, one tier) and the UIKit views; the R03-G07-09
  isolated footprint bound of 16 MB stands; the presenter test repeats 12 open/close cycles with growth under 2 MiB.
- **Constraints:** no clock, random source, network or purchase code; the candidate stays unavailable; no device
  contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.
- **Scale:** 100 levels, basins of 8, 12 or 16 rings, at most 4 slots, 141 scenarios, 8 device rows, about 120
  hashed files.

No NEEDS CLARIFICATION remains (research.md R1 … R9).

## Constitution Check

| Principle | Status |
|---|---|
| I One app | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| II Launch scope, no placeholders | Pass: real scenarios through the real core; the candidate is hidden, not stubbed. |
| III Money | Pass: premium via the shared entitlement gate; no store code in the experience. |
| IV Visuals are code | Pass: the existing GL drawings and 16 pinned sources; screenshots from the renderer. |
| V Implementation before devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Owner-only actions | Pass: signing and device handling written as owner steps; nothing done. |
| IX Evidence | Pass: run-check attestations; named-reason checks for package manifest and device rows. |
| X Completed work stays | Pass: the six earlier manifests, digests, pins, probes, saves and test names unchanged. |
| XIII Reuse | Pass: earlier lifts reused; B1 … B3 lifted (R2); one table row per script. |

Post-design re-check: unchanged (pass).

## Architecture and flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<BesselFountainPresenter>
                               │  core: BesselFountainExperienceCore (R03-G07-08, CPU truth, schema 2)
                               │  draw(core, tier) ─► BesselFountainSceneCompiler ─► BesselFountainLitDrawing
                               │                       (the geometry drawing as the fallback)
                               │  shared pieces: lifecycle, warm programs, cache slot, probes gate, words, panel,
                               │                 guide state and wiring, messenger, refusal copy
                               │  makeControls ─► SwiftUI panel + HostedUIView(SingleViewHost.installInput(InputView))
                               │  pointer ─► BesselFountainInteraction ─► PuzzleMessenger.sendMoves ─► port.send
                               │  probes(core) ─► BesselFountainFrameProbes (backdrop points, `dark`)
verify_experiences.py ──► scenario-manifest.json ◄── BesselFountainScenarios (moves)
                                                       └─ ArchivedScenarioBuilder<BesselFountainScenarios>
check_package_manifest.py ──► package-manifest.json (sha256 of tracked files, 16 shader pins)
check_device_rows.py ──► device-rows.json (pending rows BF-D1 … BF-D8)
```

Package dependency graph: Core ← Scene ← Experience (unchanged); Scene → VisualCoreExperience (already); Experience
→ VisualCoreExperienceHost (a new edge on the Fountain Experience and ExperienceTests targets, which do not have it
today, as the earlier games have). No new package. The app target adds `BesselFountainCore`, `BesselFountainScene`,
`BesselFountainExperience`.

Context lifecycle: `setup` warms the fourteen programs in `BesselFountainShaders.programOrder` and builds the lit
drawing for the open level at the core's tier; `draw` recompiles meshes only when the snapshot key (level, slot modes
and levels, selection, pending step, highlight, celebration, tier) changes; `teardown` releases every buffer and
program and drops the drawing; a memory warning (`shedCaches`) drops the GPU objects and the cached scene through
`LevelSceneCacheSlot.drop()`. Fail-closed: a setup or draw error goes to the shell's failure view (E-11); a GL program
failure sets `fallbackReason` and switches to the geometry drawing (no probes, digest unchanged); an undeclared
control is refused before the core; a missing catalog makes `prepare` throw `r03-g07.catalog`.

CPU renderer isolation: rules and digests never read pixels; probes are colour classes the runner reads at two
backdrop points (the lit drawing clears to black and draws the backdrop quad: `dark`); the sheet's glow, the crowns'
emission and the celebration are presentation only and no digest reads them. Numeric stability is the core's
(integer heights of a pinned mode table, integer levels and mode indices; R03-G07-01/02).

## Swift boundary APIs (contracts/api.md has the full list)

- The earlier lifts with their signatures unchanged; B1 … B3 as contracts/api.md lists them.
- `BesselFountainScenarios`, `BesselFountainFrameProbes`, `BesselFountainExperienceCore: SchemaOneExampling`,
  `BesselFountainExperience` (`id`, `make(id:storage:reduceMotion:reduceFlashing:)`), `BesselFountainPresenter`;
  `BesselFountainLitDrawing: LitFallbackReporting`; `BesselFountainInputView: PuzzleInputHosting`.
- No GLSL change.

## Project Structure

```text
Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitEffectSlot+Frame.swift + tests (wave 1, agent A: B1)
Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Pairs.swift + tests      (wave 1, agent B: B2, B3)
BesselFountain/Scene/BesselFountainScenarios.swift, BesselFountainSchemaExample.swift   (new, wave 1, agent E)
BesselFountain/SceneTests/BesselFountainScenarioTests.swift                             (new, wave 1, agent F)
docs/apps/bessel-fountain/device-rows.json, device-campaign.md                          (new, wave 1, agent J)
GradientLocksmith/…, ColorAlchemySpires/…, HarmonicArchipelago/…, PrismSymphony/… presenters and scenario files
                                                    (wave 2, agents L, M, N, O: one per game, adoptions of B1 … B3)
BesselFountain/Experience/BesselFountainPresenter.swift, BesselFountainExperience.swift (new, wave 2, agent G)
BesselFountain/ExperienceTests/BesselFountainPresenterTests.swift                       (new, wave 3, agent H)
BesselFountain/ExperienceTests/BesselFountainFaultTests.swift                           (new, wave 3, agent I)
Apps/VisualCore/Tests/Unit/BesselFountainCandidateTests.swift,
  Apps/VisualCore/Tests/UI/BesselFountain/BesselFountainUITests.swift                   (new, wave 3, agent K)
BesselFountain/scenario-manifest.json                                                   (generated by lead)
BesselFountain/Experience/BesselFountainLitDrawing.swift, BesselFountainInputView.swift (lead: the two conformances)
Packages/ExperiencesRound03/Package.swift, project.yml, Apps/VisualCore/App/ExperienceRegistry.swift (lead)
Catalog/registrations.json, Catalog/experiences.json (via build_catalog.py)              (lead)
scripts/check_package_manifest.py (one row, PIN_ENTRY), scripts/release_check.py,
  scripts/bessel_fountain_regression.py, scripts/test_scripts.py                        (lead)
docs/apps/*/package-manifest.json (generated), docs/api/*, README.md, Packages/*/README.md,
  docs/automatedtesting.md                                                              (lead)
```

Paths `BesselFountain/…` are under `Packages/ExperiencesRound03/`. File names of any lift are proposals; the
implementing agent may fold an extension into an existing shared file it alone owns.

**Ownership:** one writer per file; at most ten agents. Agents draft in `scratchpad/g0710/<letter>/`, never build,
commit or run heavy tests; the lead installs, builds, generates the manifests, runs every check, ticks and commits.

## Compile and test plan

1. Shared: the B1 … B3 suites on the host and on sim-27.2; the full VisualCore host run;
   `check_public_api.py --update` then check; `check_documented_api.py`.
2. Earlier games: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter <Game>Scenario` then `git diff --exit-code` on
   each `scenario-manifest.json`; on an adoption, its presenter and fault suites on sim-27.2 and sim-26.5 with the
   same probes and its package manifest `--write` then check (only adopted sources change).
3. Fountain host: `UPDATE_SCENARIO_MANIFEST=1 swift test … --filter BesselFountainScenario`, then without; the
   schema example test.
4. Simulator (package): Fountain presenter and fault tests on sim-27.2 then sim-26.5.
5. App: `xcodegen generate`; `xcodebuild_app.py --action build-for-testing` on sim-27.2, then `test-without-building`
   chunks `BesselFountainCandidateTests`, `AppModelTests`, `BesselFountainUITests` (a new, unique chunk key).
6. Scripts: `check_package_manifest.py` (seven games), `check_device_rows.py --experience r03-g07.bessel-fountain`,
   `verify_experiences.py --only r03-g07.bessel-fountain --dry-run`, the seven regression commands' host parts,
   `test_scripts.py` alone, the release-check steps, the CI local mirror (halves a and b), the reference regression in
   two chunks, `validate_autocreator`, then `build_catalog.py --check` last.

Simulator matrix: iOS 27.2 (`sim-27.2`) for all; iOS 26.5 (`sim-26.5`) for the package presenter and fault tests of
the Fountain and the four adopting games, and the regression command's sim26 part.

Deterministic fixture format: the VisualCore `ScenarioManifest` (schema 1; `controls`, `experience`, `kind` "game",
`round` 3, `scenarios` [name, seed, entries [steps, action {control, values}, result, digest], expect]), keys
sorted, LF, two-space indent.

Device automation prepared but disabled: the rows name the runner's scenarios and the UA-F13 campaign rows; nothing
runs on a device; every row "pending device campaign".

## Agent split

| Wave | Agent | Files | Hands over |
|---|---|---|---|
| 1 | A | B1 and its tests | the five lit-frame steps |
| 1 | B | B2, B3 and their tests | pair fail and sweep, ordered-if-legal |
| 1 | E | Fountain scenarios, frame probes and schema example (against contracts/api.md) | the game's moves |
| 1 | F | Fountain scenario tests | replay twice, counts, size, titles, example |
| 1 | J | device rows and campaign | rows BF-D1 … BF-D8 |
| 2 | L, M, N, O | the Locksmith, Spires, Archipelago and Prism adoptions | thinner game files |
| 2 | G | Fountain presenter and entry point | on the installed lifts |
| 3 | H, I, K | presenter tests, fault tests, app tests | |

At most ten agents at once (wave 1 five, wave 2 five, wave 3 three). The lead installs wave 1 and proves the lifts
on host and simulator before wave 2; each adoption is installed alone and its manifest, probes and presenter suites
proved; the Fountain manifest is generated only after the earlier manifests are proven byte-identical.

## Pre-mortem: Wave mathematics visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on the 16-ring basins (bf-081, bf-084)
because the revolved sheet of up to 16 rings, four emitters, the crown hoops' emission, the lids, the highlight and
clue variants, the celebration and fourteen programs at tier 0 exceed the frame budget, and the probe passes anyway.
*Causes guarded against:* sheet and crown meshes rebuilt every frame (the presenter caches by snapshot key; the
wave's motion is a uniform, not a remesh); shader compile on the first interactive frame (all fourteen programs
warmed in `setup`); probes that read the core instead of the frame (colour classes the runner reads at pixels; the
backdrop quad draws at every tier); the tier ignored (the core's tier is passed to the drawing; R03-G07-09 golden
frames exist per tier); a glow or clue mistaken for a rule (no digest reads the sheet's glow or the crowns'
emission). *Residual risk:* real frame pacing and thermal state on D1–D3, which only rows BF-D2/BF-D3 can measure.

## Complexity Tracking

None: no constitution deviation.
