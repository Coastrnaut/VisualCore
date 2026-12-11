# Implementation Plan: R03-G08-10 — Phase Prism: Implementation lock and device-ready production packaging

**Branch**: `r03-g08-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-11 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g08-10-implementation-lock-and-device-read/spec.md` (with
Clarifications, session 2026-12-11, followed as answered).

## Summary

Phase Prism becomes a registered premium candidate of the one app, ready for its integration gate X-R03-G08, with a
hashed package and a device-row definition. The lifts of R03-G04-10 … R03-G07-10 (L1 … L11, P1 … P8, Q1 … Q8,
S1 … S7, B1 … B3 and the R03-G07-10 converge checks) are used unchanged. Before the eighth presenter is written, the
read-only copy check of research.md R2 compared the seven earlier presenters, entry points, scenario-move files,
schema examples and presenter, fault, shell and scenario tests:

- **Shared (five lifts, research R2):** in VisualCoreTestSupport `ArchivedScenarioChecks.compatibilityRows` (C1)
  and `rejectionCarries` (C2); in VisualCoreExperienceHost `PresenterChecks.witnessWin` (C3); in VisualCoreExperience
  `ScenarioScript.stablySorted(_:by:)` (C4) and `ScenarioScript.firstUnsolvedPair(_:solvesAfter:)` (C5, which B2's
  `failOnFirstUnsolvedPair` then calls). Everything else the games share is game-typed glue over existing shared
  pieces or under eight lines; the generic-presenter deferral stands (R2 "Not lifted").
- **Adoption:** Gradient Locksmith adopts C1, C3, C4; Bessel Fountain C1, C2, C3, C4; B2 adopts C5 (its callers
  Locksmith, Spires and Fountain unchanged in text). Scenario manifests, probes, identifiers, words, pins, saves and
  test names stay byte-identical; package manifests are renewed for the edited files only.
- **Phase Prism (Scene, pure):** `PhasePrismScenarios` (an `ArchivedScenarioMoving` conformance, 141 scenarios, the
  open-ended Failure analog as game code), `PhasePrismFrameProbes` (backdrop points, `dark`), the schema-one example
  through `SchemaOneExampling`, and the two empty opt-ins (`QualityTierReading`, `PuzzleTutorialText`).
- **Phase Prism (Experience, iOS):** `PhasePrismPresenter` (an `ExperiencePresenter` on the shared pieces) and
  `PhasePrismExperience` (id and factory); the drawings, input and guide views are R03-G08-04 … 07's, unchanged.
- **App:** `project.yml` links three products; `ExperienceRegistry.candidates` holds `phasePrism`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row; the app model test's
  synthetic candidate id moves from `r03-g08.phase-prism` to `r03-g09.polar-waveglass` (research R1); the app model
  test's opening-seed set (`AppModelTests.swift` lines 1279–1310) is not touched here: X-R03-G08's follow-through adds
  Phase Prism to it, as it moves the candidate to `all`.
- **Scripts and docs:** one package-manifest row (shader table `pins`, no regex change, R5); release-check steps
  `package-manifest-r03-g08`, `device-rows-r03-g08` and UI chunk `n8`; `phase_prism_regression.py` gains the presenter
  run and the `package` part; `docs/apps/phase-prism/package-manifest.json`, `device-rows.json`,
  `device-campaign.md`; README, the package READMEs and `docs/automatedtesting.md`.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library (scripts).

**Primary Dependencies**: existing only. VisualCoreExperience (`ExperienceCore`, `PuzzleExperienceCore`,
`ScenarioManifest`, `ArchivedScenarioPlan`, `ScenarioScript`, `ArchivedScenarioMoving`, `ArchivedScenarioMoves`,
`SchemaOneExampling`, `BackdropFrameProbes`, `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`,
`PuzzleTutorialText`, `GuideTutorialState`, `QualityTierReading`), VisualCoreExperienceHost (`ExperiencePresenter`,
`ExperienceShell`, `ExperienceActionPort`, `FrameProbe`, `PuzzleMessenger`, `ExperienceShellKit`, `PresenterChecks`,
`FaultChecks`), VisualCoreRendering (GL host, `ResourceRegistry`, `WarmProgramSet`, `LitEffectSlot` with B1,
`LevelSceneCacheSlot`), VisualCoreUI (`HostedUIView`, `SingleViewHost`, `PuzzleInputHosting`, `PuzzleStatusMirror`,
`PuzzlePanelScaffold`, `PuzzleGuideText`, `PuzzleGuideWiring`, `LevelListView`, `SceneInteractionView`),
VisualCoreTestSupport (`ArchivedScenarioChecks`).

**Storage**: `PhasePrism/scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; the seven earlier ones are
355 … 505 KB; written only with `UPDATE_SCENARIO_MANIFEST=1`); `docs/apps/phase-prism/package-manifest.json`
(schema 1; only with `--write`); `device-rows.json` (schema 1 of feature 310). The save stays schema 2, at most
38,835 bytes of the shared 65,536 (R03-G08-08).

**Testing**: Swift Testing on the host (`swift test --package-path Packages/ExperiencesRound03 --filter
PhasePrismScenario`; the earlier games' scenario suites; `swift test --package-path Packages/VisualCore --filter
'ArchivedScenarioChecks|ScenarioScriptOrder|ScenarioScriptPairs'`) and on sim-27.2 / sim-26.5
(`scripts/xcodebuild_package.py`); app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build once,
then `test-without-building` chunks); `scripts/test_scripts.py` alone.

**Target Platform**: iOS 26+ app (simulator only here); macOS host for the pure targets.

**Project Type**: mobile app (one app target) plus SwiftPM packages.

**Performance Goals**: each host test < 10 s locally (not asserted on CI); every run < 540 s (`--max-seconds`); the
presenter compiles the 18 programs of `PhasePrismShaders.programOrder` in `setup`, never on the first interactive
frame; teardown leaves zero live GL objects.

**Constraints**: no clock, random source, network or purchase code; the candidate stays unavailable; no device
contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.

**Scale/Scope**: 100 levels (largest: 9 chambers, 3 packets, 6 traps; pp-093 the largest scene), 141 scenarios,
8 device rows, about 80 hashed files (Phase Prism tracks 72 today, plus about 10 new).

No NEEDS CLARIFICATION remains (research.md R1 … R11).

## Constitution Check

*GATE: passed before Phase 0; re-checked after Phase 1 design: unchanged (pass).*

| Principle | Status |
|---|---|
| I Proven Renderer Only | Pass: the existing OpenGL ES → ANGLE → Metal drawings; no second renderer, no GLSL change. |
| II App-Neutral Public API | Pass: C1 … C5 name no game; ProjectM types stay out; API baseline updated. |
| II-a Preserve the Reference | Pass: the seven-step reference regression in two chunks (VisualCore changes). |
| III Explicit GPU Lifecycle | Pass: programs warmed in `setup`, released in `teardown`, shed on a memory warning. |
| IV Host-Testable, Test-First | Pass: scenarios, lifts and checks on the host first; presenter on simulators. |
| V Implementation Before Devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Evidence Over Assertion | Pass: run-check attestations; named-reason package and device-row checks. |
| VII Native, Accessible UI | Pass: labelled panel buttons, VoiceOver summary, Dynamic Type; no segmented picker. |
| VIII Public APIs, Privacy | Pass: public Apple APIs; no network or tracking symbol (E-14). |
| IX Bounded Untrusted Input | Pass: undeclared controls refused before the core; malformed saves refused (G08-08). |
| X Licensing and Provenance | Pass: every file written here; no third-party code or data. |
| XI One App, Stable Identity | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| XII One Purchase, No Ads | Pass: premium through the shared entitlement gate; no store code in the experience. |
| XIII Code-Driven Visuals | Pass: the 20 pinned sources; screenshots only from the renderer. |

## Architecture and call flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<PhasePrismPresenter>      (not entitled → paywall, no frame)
                               │  core: PhasePrismExperienceCore (R03-G08-08, CPU truth, schema 2)
                               │  setup: WarmProgramSet.warm(18 programs) ─► LitEffectSlot.setUpAgain
                               │  draw(core, tier, context, frame):
                               │    follow(core) ─► refreshScene: TierSnapshotCache ◄─ PhasePrismSceneCompiler
                               │    slot.dropIfLevelChanged ─► makeEffect(level, setting, drawTier)
                               │    slot.syncMesh / syncTier / syncOrbit  (B1)
                               │    lit.setReduceMotion / setHighlight / setClues / setBeat / setCelebration
                               │    slot.renderNoting ─► PhasePrismLitDrawing   (fallback: PhasePrismGeometryDrawing)
                               │  describe(core) ─► PuzzleSummaryText.compose ─► port summary, guide
                               │  makeControls ─► PuzzlePanelScaffold + HostedUIView(SingleViewHost(InputView))
                               │  pointer ─► PhasePrismInteraction ─► deliver ─► PuzzleMessenger ─► port.send
                               │  probes(core) ─► PhasePrismFrameProbes.frameProbes (none on fallback)
verify_experiences.py ──► scenario-manifest.json ◄── ArchivedScenarioBuilder<PhasePrismScenarios>
check_package_manifest.py ──► docs/apps/phase-prism/package-manifest.json (sha256, curriculum digest, 20 pins)
check_device_rows.py ──► docs/apps/phase-prism/device-rows.json (PP-D1 … PP-D8, pending)
```

Fail-closed paths: a `setup` or `draw` error goes to the shell's failure view (E-11); a lit program or part failure
sets `fallbackReason`, releases the lit GPU objects and switches to the geometry drawing (no probe, digest
unchanged, guide note while clues are on); an undeclared control or a value count or range outside the declaration is
refused by the engine before the core; a non-whole value is refused `r03-g08.not-whole`; a missing or unreadable
catalog makes `prepare` throw `r03-g08.catalog`; a missing manifest scenario, a changed hashed file or a device row
with a result fails its check by name; a lift's check that cannot find what it checks reports a problem, never a pass.

CPU renderer isolation: rules and digests never read pixels; probes are colour classes the runner reads at two
backdrop points; bead shimmer, ring gold, cage red, glass tint and the celebration are presentation only.

## Package dependency graph

```text
VisualCoreExperience ◄── PhasePrismCore ◄── PhasePrismScene ◄── PhasePrismExperience ──► VisualCoreExperienceHost (new)
                                                   ▲                     ▲   └──► VisualCoreRendering, VisualCoreUI
VisualCoreTestSupport ◄── PhasePrismSceneTests ────┘   PhasePrismExperienceTests ──► VisualCoreExperienceHost (new)
App target VisualCore ──► PhasePrismCore, PhasePrismScene, PhasePrismExperience (project.yml, new)
```

The only package edges added are the two `VisualCoreExperienceHost` products (iOS condition) on
`PhasePrismExperience` and `PhasePrismExperienceTests` (research R7), as Bessel Fountain's `6fadcf2be`. No new
package or target; the conformances need no edge (R10). C1/C2 live in VisualCoreTestSupport (already a dependency of
every SceneTests target), C3 in VisualCoreExperienceHost, C4/C5 in VisualCoreExperience.

## XcodeGen links

`project.yml`, app target `VisualCore`, after the Bessel Fountain entries (line 372):

```yaml
      - package: ExperiencesRound03
        product: PhasePrismCore
      - package: ExperiencesRound03
        product: PhasePrismScene
      - package: ExperiencesRound03
        product: PhasePrismExperience
```

Then `xcodegen generate` (new UI test folder `Apps/VisualCore/Tests/UI/PhasePrism/` runs 0 tests without it).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g08-10-implementation-lock-and-device-read/
├── spec.md, checklists/   # specify, clarify
├── plan.md                # this file
├── research.md            # R1 … R11, the copy check
├── data-model.md
├── quickstart.md
├── contracts/api.md
└── tasks.md               # /speckit-tasks (not created here)
```

### Source code, file ownership and agents (one writer per file; shared files lead-only)

```text
Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks+Rows.swift (new, wave 1, agent A: C1, C2)
Packages/VisualCore/Tests/VisualCoreTestSupportTests/ArchivedScenarioChecksRowsTests.swift   (new, wave 1, agent A)
Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/PresenterChecks+Win.swift      (new, wave 1, agent B)
Packages/VisualCoreRendering/Tests/VisualCoreExperienceHostTests/PresenterChecksWinTests.swift (new, wave 1, B)
Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Order.swift          (new, wave 1, agent C: C4, C5)
Packages/VisualCore/Tests/VisualCoreExperienceTests/ScenarioScriptOrderTests.swift            (new, wave 1, agent C)
PhasePrism/Scene/PhasePrismScenarios.swift, PhasePrismSchemaExample.swift,
  PhasePrismExperienceCore+QualityTier.swift; PhasePrism/Core/PhasePrismTutorial+Text.swift  (new, wave 1, agent E)
PhasePrism/SceneTests/PhasePrismScenarioTests.swift                                         (new, wave 1, agent F)
docs/apps/phase-prism/device-rows.json, device-campaign.md                                  (new, wave 1, agent J)
GradientLocksmith/Scene/GradientLocksmithScenarios.swift, SceneTests/…ScenarioTests.swift,
  ExperienceTests/GradientLocksmithPresenterTests.swift                       (wave 2, agent L: C1, C3, C4 adoption)
BesselFountain/Scene/BesselFountainScenarios.swift, SceneTests/…ScenarioTests.swift,
  ExperienceTests/BesselFountainPresenterTests.swift                      (wave 2, agent M: C1 … C4 adoption)
PhasePrism/Experience/PhasePrismPresenter.swift, PhasePrismExperience.swift                 (new, wave 2, agent G)
PhasePrism/ExperienceTests/PhasePrismPresenterTests.swift, PhasePrismShellTest.swift        (new, wave 3, agent H)
PhasePrism/ExperienceTests/PhasePrismFaultTests.swift                                       (new, wave 3, agent I)
Apps/VisualCore/Tests/Unit/PhasePrismCandidateTests.swift,
  Apps/VisualCore/Tests/UI/PhasePrism/PhasePrismUITests.swift                               (new, wave 3, agent K)
Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Pairs.swift  (lead: B2 calls C5, four lines)
Packages/VisualCore/Tests/VisualCoreTestSupportTests/ArchivedScenarioChecksTests.swift (lead: `private` dropped from
  CounterCore, CounterBase, CounterGame so the C1/C2 tests reuse the test game; no other change)
PhasePrism/scenario-manifest.json, docs/apps/*/package-manifest.json                        (generated by lead)
Packages/ExperiencesRound03/Package.swift, project.yml, Apps/VisualCore/App/ExperienceRegistry.swift,
  Apps/VisualCore/Tests/Unit/AppModelTests.swift (synthetic id → r03-g09)                   (lead)
Catalog/registrations.json, Catalog/experiences.json (via build_catalog.py), the test fixture catalog copies (lead)
Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift (registrations list)   (lead)
scripts/check_package_manifest.py (one row), scripts/release_check.py (two steps, chunk n8),
  scripts/phase_prism_regression.py (presenter run, package part), scripts/test_scripts.py    (lead)
docs/api/visualcore-public-api.txt, README.md, Packages/VisualCore/README.md,
  Packages/VisualCoreRendering/README.md, docs/automatedtesting.md                          (lead)
```

Paths `PhasePrism/…`, `GradientLocksmith/…`, `BesselFountain/…` are under `Packages/ExperiencesRound03/`. File names
of the lifts are proposals; an agent may not fold its extension into an existing shared file (those are lead-only).

**Agent rules:** at most ten at once; each drafts in `scratchpad/g0810/<letter>/` against contracts/api.md and hands
over whole files; agents never build, commit, push or run heavy tests; the lead installs each file, builds, generates
the manifests, runs every check in the foreground (< 540 s each), retests every agent result before a task is ticked,
and commits. Agents' files are scanned for e-mail-like strings, UUIDs and absolute paths before commit.

## Agent split

| Wave | Agent | Files | Hands over |
|---|---|---|---|
| 1 | A | C1, C2 and tests | compatibility-row and rejection-coverage checks, GL/BF texts (`CounterGame`) |
| 1 | B | C3 and tests | level-one witness win check (tests on `KitPresenter`, no test core) |
| 1 | C | C4, C5 and tests | stable key sort, first unsolved pair |
| 1 | E | Phase Prism scenarios, probes, schema example, two opt-ins | the game's moves (R3a) |
| 1 | F | Phase Prism scenario tests | replay twice, counts, size, titles, example, C1/C2 use |
| 1 | J | device rows and campaign | PP-D1 … PP-D8 |
| 2 | L, M | Locksmith and Fountain adoptions | thinner test and scenario files |
| 2 | G | Phase Prism presenter and entry point | on the installed lifts |
| 3 | H, I, K | presenter and shell tests, fault tests, app tests | |

Wave 1 six agents, wave 2 three, wave 3 three. The lead installs wave 1, proves C1 … C5 on the host (C3 also on
sim-27.2) and edits B2 to call C5 before wave 2; each adoption is installed alone and its manifests, probes and
presenter suites are proved; the Phase Prism manifest is generated only after the seven earlier manifests are proven
byte-identical. The lead runs Spec Kit (tasks, analyze, implement, converge) itself.

## Host SwiftPM commands

```bash
swift test --package-path Packages/VisualCore --filter 'ArchivedScenarioChecks|ScenarioScriptOrder|ScenarioScriptPairs'
UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 --filter \
  'HarmonicHelixScenario|RippleClockworkScenario|PrismSymphonyScenario|HarmonicArchipelagoScenario|'\
'ColorAlchemySpiresScenario|GradientLocksmithScenario|BesselFountainScenario'
git diff --exit-code -- Packages/ExperiencesRound03/*/scenario-manifest.json   # the seven earlier manifests
UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismScenario
swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismScenario
swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'
swift test --package-path Packages/VisualCore
```

The second and third regenerate all seven earlier manifests (one filter string; the shell joins the two quoted
halves) before Phase Prism's is written; under run-check the same filter is one argv element and the seven paths are
written out (tasks.md `SEVEN`). The last three are CI's halves b and a (`.github/workflows/ci.yml:286-292`; Phase
Prism is already in half b) and the VisualCore host run; each runs in its own foreground call, never with a trailing
`&`.

## Simulator matrix

| Run | sim-27.2 | sim-26.5 |
|---|---|---|
| C3 suite (VisualCoreRendering package, `PresenterChecksWinTests`) | yes | no |
| Phase Prism presenter, shell and fault tests (`regression --only sim27` / `sim26`) | yes | yes |
| Phase Prism memory (`PresenterMemory`, isolated) | yes | no |
| GL and BF presenter and fault suites (C3 adoption) | yes | yes |
| App build-for-testing, unit chunk, UI chunk `n8` | yes | no |

Simulators are chosen by runtime (`sim-27.2`, `sim-26.5`), never by an identifier. iOS 26 runs here because the gate
packages for a device campaign (as R03-G07-10 did); system accessibility audits wait for devices.

## Deterministic fixture format

ScenarioManifest schema 1: `controls` (the core's 13 declared controls), `experience` `r03-g08.phase-prism`, `kind`
"game", `round` 3, `scenarios` [{`name`, `seed` 0, `entries` [{`steps`, `action` {`control`, `values`}, `result`,
`digest`}], `expect` {`outcome`, `digest`, `probes`}}]; keys sorted, LF, two-space indent; every expectation reached
by play, never written by hand. Package manifest schema 1: `experience`, `files` [{`path`, `sha256`}] sorted by path,
`curriculum_digest`, `shader_pins` (20), `schema`.

## Device automation prepared but disabled

The rows name the runner's scenarios and the campaign's procedures; `guard-device` refuses every device step until
ImplementationLock-100; nothing installs, launches or lists a device; every row is "pending device campaign" on D1,
D2, D3 in that order (D3 stays on iPadOS 26.5); signing, trust and unlock are owner steps (BLOCKED_OWNER_ACTION when
the campaign starts).

## Memory budget

The presenter holds one lit drawing (one level, one tier: at most 9 chambers, 3 packets, 6 traps, 18 programs), the
`TierSnapshotCache` of the shown tier plus kept tiers (dropped to the shown one on a memory warning) and the UIKit
views. Bounds: the R03-G08-09 isolated footprint of 16 MB; growth under 2 MiB over 12 open/close cycles
(`PresenterChecks.memoryCycles`, isolated key `PHASE_PRISM_MEMORY_ISOLATED`); zero live GL objects after teardown and
after a memory warning then close; the save at most 38,835 of 65,536 bytes; the manifest < 4 MiB. On D3 no number is
claimed (PP-D2, PP-D3).

## Compile and test plan (run-check names, gate R03-G08-10)

`python3 scripts/migration_ledger.py run-check --gate R03-G08-10 --name <name> -- <argv>`, one argv per name (no
shell, no `&&`; an environment switch as `env NAME=1 …`; a rerun takes a numbered suffix). In this order (tasks.md):

1. Setup: `duplicate-check` (`test ! -e …` over the four paths), `api-before`; `baseline`, `scenarios-before`,
   `adopters-before-sim27`, `adopters-before-sim26` (the probe and manifest references).
2. Shared: `shared-host` (C1 … C5 suites), `shared-rendering` (C3 on sim-27.2), `adopt-spires-manifest-write`,
   `adopt-spires-manifest` (B2 on C5: Spires', Locksmith's and Fountain's manifests), `api-baseline`
   (`check_public_api.py --update`, then the check), `api-documented` (`check_documented_api.py --sources
   Packages/VisualCore/Sources`), `api-documented-rendering` (`--sources
   Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost`, C3's module; R03-G07-10 named
   `…/Sources/VisualCoreRendering` for B1), `vc-host` (VisualCore host).
3. Earlier games: `adopt-locksmith-host`, `adopt-locksmith-manifest`, `adopt-locksmith-sim27`,
   `adopt-locksmith-sim26`, `adopt-locksmith-package-delta`, `adopt-locksmith-package-write`,
   `adopt-locksmith-package`; the same seven `adopt-fountain-*`; `earlier-manifests-write`, `earlier-manifests`
   (regenerate the seven manifests, `git diff --exit-code`).
4. Phase Prism host: `package-deps` (`swift build` of the package after the two edges, with the Scene files of
   T-018 and T-030 installed), `regression-settings` (the script tests of `phase_prism_regression.py`'s new settings,
   before any simulator run that uses them).
5. Simulator (package): `sim27-presenter`, `sim26-presenter` (`phase_prism_regression.py --only sim27` / `sim26`,
   now with the presenter run), then `memory` (`--only memory`, alone).
6. Scenarios: `host-scenarios-write`, `host-scenarios`, `host-scenarios-rewrite`, `host-scenarios-identical` (the
   new manifest staged first, so `git diff --exit-code` compares the rewrite with it; an untracked file never differs).
7. App: `xcodegen`, `real-catalog` (`swift test --package-path Packages/VisualCore --filter Catalog`: RealCatalogTests,
   CatalogSearchTests and the fixture-catalog suites, as R03-G04-10 … R03-G06-10), `app-build-for-testing`,
   `app-unit` (`VisualCoreTests/PhasePrismCandidateTests`, `VisualCoreTests/AppModelTests`; CatalogSearchTests is a
   VisualCore package suite, run by `real-catalog`), `app-ui` (`VisualCoreUITests/PhasePrismUITests`); then, with the
   registration in place, `runner-plan` (`verify_experiences.py --only r03-g08.phase-prism --runtime 27 --dry-run`)
   and `content-audit`.
8. Scripts: `package-manifest-row`, `package-manifest-write`, `package-manifest`, `regression-package`
   (`--only package`), `device-rows`, `device-rows-tests`, `release-steps` (the two new release-check steps),
   `no-device-claims`, `script-tests` (alone).
9. Gate close: `phase-prism-regression`; `fountain-regression`, `locksmith-regression`, `spires-regression`,
   `archipelago-regression`, `prism-regression`, `ripple-regression`, `helix-regression` (`--only host`);
   `helix-package`, `ripple-package`, `prism-package`, `archipelago-package`, `spires-package`; `ci-local-a`,
   `ci-local-b`, `vc-host-all`; `reference-1`, `reference-2`; `app-build-for-testing-2`, `app-unit-2`, `app-ui-2`
   only if an app-linked source changed after `app-ui`; `docs`, `docs-steering`; then `catalog-check`
   (`build_catalog.py --check`) last; `prepush_scan.py` before every push; `gh run list` between steps.

## Pre-mortem: Wave mathematics visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on pp-093 (the largest scene)
because the sum-of-sines light paths u(t) = Σ A_i sin(ω_i t + φ_i) sampled along up to 9 chambers and 3 packets, the
beads' travelling shimmer, six trap cages, thin-film glass tinted per dial, highlight and clue variants, the
celebration and 18 programs exceed the frame budget at tier 0, and the probe passes anyway. *Causes guarded against:*
path meshes rebuilt every frame (the presenter caches the compiled scene by snapshot key; the shimmer is a uniform
beat, not a remesh); a shader compiled on the first interactive frame (all 18 warmed in `setup`); probes read from the
core instead of the frame (colour classes at backdrop pixels, every palette's backdrop channel at most 0.05, none on
the fallback); the tier ignored (`drawTier(lookCount:)` passed to the drawing; R03-G08-09 golden frames per tier and
32 parity pairs within 2/255); a glow mistaken for a rule (no digest reads shimmer, gold or red; intensities are exact
numerators over 4^layer in the core); quantized ω_i ratios and quarter-turn phases keep every frame's geometry a
function of the integer setting. *Residual risk:* real frame pacing and thermal state on D1–D3, which only PP-D2 and
PP-D3 can measure after ImplementationLock-100.

## Complexity Tracking

None: no constitution deviation.

## Analysis amendment log (2026-12-11)

`/speckit-analyze` read every artifact against the tree at `9d49fa230`; each finding was fixed in the artifacts.

- A1 (medium, inconsistency): the host commands regenerated three manifests; tasks and SC-R03G0810-006 regenerate all
  seven. §Host SwiftPM commands now uses the seven-game filter.
- A2 (medium, design): C3's `where P.Core: PuzzleExperienceCore` forced a test puzzle core into
  VisualCoreExperienceHostTests, which has none (`TallyPuzzle` lives in VisualCoreTestSupportTests, 292 lines). C3
  now takes `probeValues: (P.Core) -> [String: String]` (games pass `<Game>Presenter.probeValues`, which is
  `core.probeValues`) and reads the witness before opening; its tests reuse `KitPresenter`, the sample core and
  `ExperienceShellKitWinTests.witness`. Contract C3, research C3, T-005, T-006, T-013, T-014, T-019 amended.
- A3 (low, path): `api-documented-rendering` is `check_documented_api.py --sources
  Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost` (C3's module; R03-G07-10's attestation named
  `…/VisualCoreRendering`, B1's module). §Compile and test plan step 2.
- A4 (medium, order): `phase_prism_regression.py`'s settings (presenter run, package part) and their script test
  (`regression-settings`, T-023) come before `sim27-presenter` / `sim26-presenter`; T-023 also replaces
  `test_the_settings_have_no_presenter_run_and_no_package_part` with Bessel Fountain's settings test shape.
- A5 (low, completeness): run-check takes one argv, no shell; §Compile and test plan lists every name tasks.md uses
  (write, diff, delta and rerun steps included), in the task order.
- A6 (low, underspecified): C1's Phase Prism arguments are `["prism.phase", "prism.harmonic"]`, noun "move",
  `commitLast` true; recorded in spec Clarifications Q2 and contract C1 (T-029 already said so).
- A7 (medium, wrong command): `real-catalog` is `swift test --package-path Packages/VisualCore --filter Catalog`
  (R03-G04-10 … R03-G06-10; R03-G07-10 recorded `build_catalog.py --check` under that name and met the stale
  registrations list only in `vc-host`, `605df945c`); `catalog-check` (`build_catalog.py --check`) stays last. T-026.
- A8 (medium, vacuous evidence): `VisualCoreTests/CatalogSearchTests` names no app test class (the suite is in
  `Packages/VisualCore/Tests/VisualCoreExperienceTests`), so the app chunk ran nothing for it and the enumeration guard
  had nothing to compare; dropped from `app-unit` (T-028, quickstart), covered by `real-catalog`.
- A9 (low, precision): the opening-seed set stays as it is (X-R03-G08's follow-through adds Phase Prism; spec
  Assumptions, data-model); §Summary "App" now says so. T-025 cites lines 1279–1310 and the comment of 135–137.
- A10 (medium, missed caller): B2's `failOnFirstUnsolvedPair` is also Bessel Fountain's (`BesselFountainScenarios
  .swift:561`); spec Q1, research C5 and the contract name three callers, and T-011 regenerates and diffs BF's
  manifest with CAS's and GL's.
- A11 (medium, omission): C1 and C2 are statics of the generic `ArchivedScenarioChecks<Game>`; their tests need a
  game, and the only one (`CounterGame` of `ArchivedScenarioChecksTests.swift`) is `private`. The lead drops `private`
  from `CounterCore`, `CounterBase`, `CounterGame` (T-009); T-003 reuses it. No new test game.
- A12 (medium, order): the presenter's `probes` reads `PhasePrismFrameProbes` (in `PhasePrismScenarios.swift`, as
  Bessel Fountain's presenter does), so T-022's `package-deps` build installs T-030 too; T-031 installs only T-029.
- A13 (medium, vacuous check): `git diff --exit-code` never reports an untracked file; T-031 stages the new manifest
  before `host-scenarios-rewrite` and `host-scenarios-identical`.
- A14 (medium, CI): `scripts/test_scripts.py`'s linked-products list must change in the commit that edits
  `project.yml` (T-025), not at T-038, or any push between fails CI's script tests (lesson of R03-G07-10).
- A15 (low, wording): the RealCatalogTests registrations list (lines 215–229) gains the id with R03-G07-10's comment
  "a registered candidate until X-R03-G08."; the integrated list (lines 60–79) waits for X-R03-G08. T-026.
- A16 (low, prerequisite): R03-G08-09 is ready, not recorded (ledger, 2026-12-11); T-001 asserts it is recorded pass
  before this feature's implementation starts.
- A17 (low, usability): quickstart's seven-game filter was broken across lines inside its quotes; it now names the
  seven suites and the join rule, and step 7 runs the catalog suites and the catalog check last.
- A18 (checked, no change): `QualityTierReading` (`PuzzleCoreParts+Presenter.swift:199`), `qualityTier` (line 74) and
  `qualityTiers` 4 (line 108), `PrismTutorial` statics (98, 106, 116), `PhasePrismLitDrawing: LitFallbackReporting`
  (line 627), `PhasePrismInputView: SceneInteractionView`, the `pins` table (line 67, 20 names) and its decoy (271),
  `PIN_TABLE`, `Package.swift:67/92/117-160`, `project.yml:372`, `ExperienceRegistry.swift:217`, UI chunk `n8`
  unused, `ci.yml` halves, the curriculum digest and facts (pp-001 … pp-005, pp-022, pp-041, 9/3/6/10/12), round3.md
  lines 9482 … 9615, GL ScenarioTests 109–135, BF 130–147 and 152–185, GL Scenarios 312–322, BF 379–393, B2 lines
  40–46, the presenter, entry-point, scenario and schema-example line counts, 72 tracked Phase Prism files. Game
  identity: one mechanic (quarter-turn phase dials and harmonic steps under a move budget, then Check) and one shader
  signature (18 programs, 20 pinned sources) stated in spec "Identity" and unchanged. Devices: none before
  ImplementationLock-100 (T-037 [device] only), D1 → D2 → D3, D3 stays on iPadOS 26.5. Money: no ads, tracking,
  store code. Hygiene: lines ≤ 120, LF, no absolute user path, e-mail-like string or UUID; task ids unchanged.
- A19 (implement round 1, 2026-12-11; Phase Prism's tick rule): Phase Prism's play refuses an action whose tick is
  not above its last (`staleTick`, `PhasePrismPlay.swift:234`, `lastTick` 0 at the opening; every earlier game
  refuses only a tick below it). In the scenarios (T-030) the Gesture analog therefore plays the witness one step
  apart (`gap: max(gap, 1)`, the closest the rule allows), the Rejection scenario idles one step before the play
  refusals so that each reaches its own rule, and the Failure rows' last refusal is the full rule code
  `action.rule.r03-g08.budgetExhausted`. C2 names the scenario in all three texts ("<scenario> lacks <code>",
  "<scenario> accepts an action", "<scenario> missing"; contracts/api.md). The adoption tasks T-013 and T-014 keep
  every issue text byte-equal, now recorded by C3; T-020's fault tests run on pp-001, as Bessel Fountain's do.
- A20 (implement round 1, 2026-12-11; new lift C6): the presenter and fault suites of T-019 and T-020 failed 23 of 29
  tests on iOS 27.2 and 26.5 with `staleTick`: the shared kit sent several actions within one engine step, which
  the app's frames never do. Lift C6 in VisualCoreRendering: `ExperienceShellKit.actionGap` (init parameter, default
  0, clamped 0 … 1,000) runs that many engine steps before each action of `send` and `bareDigest`, and
  `step(_:)` before any other send; `ExperienceShell.run(steps:)` (debug and automation builds) runs steps and
  refreshes the port's summary without a new revision; `ExperiencePortForwarder.beforeEach` and
  `FaultChecks.pointerActions(…, beforeEach:)` call a hook per action and per event; `PresenterChecks.moveAndBack`
  steps before its port send. Every earlier game keeps the gap 0 and sends exactly as before; Phase Prism's kit
  passes 1. Tests: `ExperienceShellKitGapTests` (6). The rule and the scenarios are unchanged.
- A21 (implement round 1, 2026-12-11; checked output): `verify_experiences.py --dry-run` plans the runner's nine
  standard scenarios per experience (launch-first-frame … cancel-prepare), as it did for Bessel Fountain at
  R03-G07-10; the 141 scenarios are the manifest's, asserted by `host-scenarios` (15 tests) and the manifest itself
  (141 entries, keys sorted, LF, 363,819 bytes), so T-031's "listing 141 scenarios" reads "exit 0 with Phase Prism
  planned". The catalog row also takes the registration's summary in place of the round's one-line concept, as
  Bessel Fountain's did; `available` stays false. The registration's capabilities are at most 40 characters each
  (`build_catalog.py` refused the longer first draft).
- Coverage: FR-001 T-025; FR-002 T-018, T-021, T-022; FR-003 T-018, T-025, T-027; FR-004 T-019, T-021, T-024;
  FR-005 T-020, T-029 … T-031; FR-006 T-026; FR-007 T-032, T-033; FR-008 T-023, T-032, T-033; FR-009 T-034; FR-010
  T-035; FR-011 T-027, T-028; FR-012 T-003 … T-017, T-040, T-042, T-044. SC-001 T-028; SC-002 T-029, T-031; SC-003
  T-019, T-024; SC-004 T-032, T-033; SC-005 T-034, T-035; SC-006 T-011, T-015 … T-017, T-039, T-040; SC-007 T-041;
  SC-008 T-036. 12/12 FR, 8/8 SC; no constitution conflict; no critical or high finding. Re-run after the amendments:
  no blocker.
