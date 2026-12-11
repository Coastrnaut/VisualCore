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
- **Adoption:** Gradient Locksmith adopts C1, C3, C4; Bessel Fountain C1, C2, C3, C4; B2 adopts C5 (Locksmith and
  Spires unchanged in text). Scenario manifests, probes, identifiers, words, pins, saves and test names stay
  byte-identical; package manifests are renewed for the edited files only.
- **Phase Prism (Scene, pure):** `PhasePrismScenarios` (an `ArchivedScenarioMoving` conformance, 141 scenarios, the
  open-ended Failure analog as game code), `PhasePrismFrameProbes` (backdrop points, `dark`), the schema-one example
  through `SchemaOneExampling`, and the two empty opt-ins (`QualityTierReading`, `PuzzleTutorialText`).
- **Phase Prism (Experience, iOS):** `PhasePrismPresenter` (an `ExperiencePresenter` on the shared pieces) and
  `PhasePrismExperience` (id and factory); the drawings, input and guide views are R03-G08-04 … 07's, unchanged.
- **App:** `project.yml` links three products; `ExperienceRegistry.candidates` holds `phasePrism`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row; the app model test's
  synthetic candidate id moves from `r03-g08.phase-prism` to `r03-g09.polar-waveglass` (research R1).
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
| 1 | A | C1, C2 and tests | compatibility-row and rejection-coverage checks, GL/BF texts |
| 1 | B | C3 and tests | level-one witness win check |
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
UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 \
  --filter 'GradientLocksmithScenario|BesselFountainScenario|ColorAlchemySpiresScenario'
git diff --exit-code -- Packages/ExperiencesRound03/*/scenario-manifest.json
UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismScenario
swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismScenario
swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'
swift test --package-path Packages/VisualCore
```

The last three are CI's halves b and a (`.github/workflows/ci.yml:286-292`; Phase Prism is already in half b) and the
VisualCore host run; each runs in its own foreground call, never with a trailing `&`.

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

`python3 scripts/migration_ledger.py run-check --gate R03-G08-10 --name <name> -- <argv>`, in this order:

1. `duplicate-check`: no registration, presenter, manifest, package manifest or device rows exist for the id.
2. Shared: `shared-host` (C1 … C5 suites), `shared-rendering` (C3 on sim-27.2), `vc-host` (VisualCore host),
   `api-baseline` (`check_public_api.py --update`, then check), `api-documented`, `api-documented-rendering`.
3. Earlier games: `earlier-manifests` (regenerate the seven manifests, `git diff --exit-code`), `adopt-locksmith-host`,
   `adopt-locksmith-sim27`, `adopt-locksmith-sim26`, `adopt-locksmith-package`, `adopt-fountain-host`,
   `adopt-fountain-sim27`, `adopt-fountain-sim26`, `adopt-fountain-package`, `adopt-spires-manifest` (C5 via B2).
4. Phase Prism host: `package-deps` (`swift build` of the package after the two edges), `host-scenarios` (141 twice,
   regeneration identical, schema example).
5. Simulator (package): `sim27-presenter`, `sim26-presenter` (`phase_prism_regression.py --only sim27` / `sim26`),
   `memory` (`--only memory`).
6. App: `xcodegen`, `app-build-for-testing`, `app-unit` (`PhasePrismCandidateTests`, `AppModelTests`,
   `CatalogSearchTests`), `app-ui` (`VisualCoreUITests/PhasePrismUITests`), `real-catalog`.
7. Scripts: `package-manifest-row` (script tests of the row), `package-manifest`, `device-rows`, `no-device-claims`,
   `runner-plan` (`verify_experiences.py --only r03-g08.phase-prism --dry-run`), `content-audit`, `regression-package`
   (`--only package`), `script-tests` (alone), `release-steps` (the new release-check steps).
8. Gate close: `ci-local-a`, `ci-local-b`, `reference-1`, `reference-2`, `docs`, `docs-steering`, then
   `catalog-check` (`build_catalog.py --check`) last; `prepush_scan.py` before every push; `gh run list` between steps.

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
