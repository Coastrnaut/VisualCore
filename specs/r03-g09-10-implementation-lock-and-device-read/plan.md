# Implementation Plan: R03-G09-10 — Polar Waveglass: Implementation lock and device-ready production packaging

**Branch**: `r03-g09-10-implementation-lock-and-device-read` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g09-10-implementation-lock-and-device-read/spec.md` (with
Clarifications, session 2026-12-22, followed as answered).

## Summary

Polar Waveglass becomes a registered premium candidate of the one app, ready for its integration gate X-R03-G09,
with a hashed package and a device-row definition. The lifts of R03-G04-10 … R03-G08-10 (L1 … L11, P1 … P8,
Q1 … Q8, S1 … S7, B1 … B3, C1 … C6 and the R03-G07-10 converge checks) are used unchanged. Before the ninth
presenter is written, the read-only copy check of research.md R2 compared Phase Prism's packaging files, the model
Polar Waveglass would follow, with the seven earlier games', and read every body Polar would otherwise copy:

- **Shared (five lifts, research R2):** in VisualCoreExperience `ScenarioScript.failOpenOnFirstUnsolvedPair` (D1, the
  Failure-analog lift: Phase Prism's open-ended `fail()`); in VisualCoreTestSupport
  `ArchivedScenarioChecks.openFailureRows` (D2) and `injectionResults` (D3), Phase Prism's open Failure-row and
  injection checks; in the app test targets `CandidateRegistrationChecks` (D4, the candidate unit tests, 152 of 157
  normalized lines equal in all eight games) and `PuzzlePanelUI` (D5, the UI tests' helper block). The presenter's
  shared windows are game-typed glue over existing shared pieces; the generic-presenter deferral stands (R2).
- **Adoption:** Phase Prism adopts D1, D2, D3 (its scenario manifest byte-identical, its scenario tests' names and
  issue texts unchanged); the eight earlier games adopt D4 (`.integrated`) and D5 (test names and counts unchanged).
  Phase Prism's package manifest is renewed for its two edited files only.
- **Polar Waveglass (Scene, pure):** `PolarWaveglassScenarios` (an `ArchivedScenarioMoving` conformance, 141
  scenarios, Failure through D1), `PolarWaveglassFrameProbes` (backdrop corners, `dark`), the schema-one example
  through `SchemaOneExampling`, the empty `QualityTierReading` opt-in (`PolarTutorial: PuzzleTutorialText` exists).
- **Polar Waveglass (Experience, iOS):** `PolarWaveglassPresenter` (an `ExperiencePresenter` on the shared pieces,
  `probes(_:)` required) and `PolarWaveglassExperience` (id and factory); the drawings, input and guide views are
  R03-G09-04 … 07's, unchanged.
- **App:** `project.yml` links three products; `ExperienceRegistry.candidates` holds `polarWaveglass`;
  `Catalog/registrations.json` gains the entry; `scripts/build_catalog.py` fills the catalog row; the app model
  test's synthetic candidate id moves from `r03-g09.polar-waveglass` to `r03-g10.standing-wave-garden` (research
  R1); the opening-seed set is untouched (X-R03-G09's follow-through adds Polar Waveglass).
- **Scripts and docs:** one package-manifest row (shader table `pins`, 19 names, no regex change, R5); release-check
  steps `package-manifest-r03-g09`, `device-rows-r03-g09` and UI chunk `n9`; `polar_waveglass_regression.py` gains
  the presenter run and the `package` part; `docs/apps/polar-waveglass/package-manifest.json`, `device-rows.json`,
  `device-campaign.md`; README, `Packages/VisualCore/README.md` and `docs/automatedtesting.md`.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency, `@MainActor` presenter); Python 3 standard library (scripts).

**Primary Dependencies**: existing only. VisualCoreExperience (`ExperienceCore`, `PuzzleExperienceCore`,
`ScenarioManifest`, `ArchivedScenarioPlan`, `ScenarioScript` with S1, S2, B2, B3, C4, C5, `ArchivedScenarioMoving`,
`ArchivedScenarioMoves`, `SchemaOneExampling`, `BackdropFrameProbes`, `TierSnapshotCache`, `PuzzleCoreParts`,
`PuzzleSummaryText`, `PuzzleTutorialText`, `GuideTutorialState`, `QualityTierReading`), VisualCoreExperienceHost
(`ExperiencePresenter`, `ExperienceShell`, `ExperienceActionPort`, `FrameProbe`, `PuzzleMessenger`,
`ExperienceShellKit` with C6 `actionGap`, `PresenterChecks` with C3 `witnessWin` and `forcedLitFallback`,
`FaultChecks`), VisualCoreRendering (GL host, `ResourceRegistry`, `WarmProgramSet`, `LitEffectSlot` with B1 and
`probesAllowed`, `LevelSceneCacheSlot`), VisualCoreUI (`HostedUIView`, `SingleViewHost`, `PuzzleInputHosting`,
`PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleGuideText`, `PuzzleGuideWiring`, `LevelListView`,
`SceneInteractionView`), VisualCoreTestSupport (`ArchivedScenarioChecks` with C1, C2).

**Storage**: `PolarWaveglass/scenario-manifest.json` (ScenarioManifest schema 1, < 4 MiB; Phase Prism's is 363,819
bytes; written only with `UPDATE_SCENARIO_MANIFEST=1`); `docs/apps/polar-waveglass/package-manifest.json` (schema
1; only with `--write`); `device-rows.json` (schema 1 of feature 310). The save stays schema 2, at most 51,747 bytes
of the shared 65,536 (R03-G09-08).

**Testing**: Swift Testing on the host (`swift test --package-path Packages/ExperiencesRound03 --filter
PolarWaveglassScenario`; the eight earlier games' scenario suites; `swift test --package-path Packages/VisualCore
--filter 'ScenarioScriptOpen|ArchivedScenarioChecksOpen|…'`) and on sim-27.2 / sim-26.5
(`scripts/xcodebuild_package.py`); app unit and UI tests through `scripts/xcodebuild_app.py` on sim-27.2 (build once,
then `test-without-building` chunks); `scripts/test_scripts.py` alone.

**Target Platform**: iOS 26+ app (simulator only here); macOS host for the pure targets.

**Project Type**: mobile app (one app target) plus SwiftPM packages.

**Performance Goals**: each host test < 10 s locally (not asserted on CI); every run < 540 s (`--max-seconds`); the
presenter compiles the 17 programs of `PolarWaveglassShaders.programOrder` in `setup`, never on the first
interactive frame; teardown leaves zero live GL objects.

**Constraints**: no clock, random source, network or purchase code; the candidate stays unavailable; no device
contact; shared additions documented (`///`), API baseline updated, reference regression in two chunks.

**Scale/Scope**: 100 levels (largest: 4 lenses, 6 gates, 8 shards, budget 14; pw-095 the largest scene, 18,838
vertices at detail row 0), 141 scenarios, 8 device rows, 84 hashed files (74 tracked today, 10 new),
nine app candidate tests and nine UI tests on D4 and D5.

No NEEDS CLARIFICATION remains (research.md R1 … R11).

## Constitution Check

*GATE: passed before Phase 0; re-checked after Phase 1 design: unchanged (pass).* Constitution 2.0.0 (ADR-0010).

| Principle | Status |
|---|---|
| I Proven Renderer Only | Pass: the existing OpenGL ES → ANGLE → Metal drawings; no second renderer, no GLSL change. |
| II App-Neutral Public API | Pass: D1 … D3 name no game; ProjectM types stay out; API baseline updated. |
| II-a Preserve the Reference | Pass: the seven-step reference regression in two chunks (VisualCore changes). |
| III GPU Lifecycle, Thread Ownership | Pass: warm in `setup`, release in `teardown` and on a memory warning. |
| III (threads) | Pass: `@MainActor` presenter; GL only in the host's calls on its context's thread. |
| IV Host-Testable, Test-First | Pass: scenarios, lifts and checks on the host first; presenter on simulators. |
| V Implementation Before Devices | Pass: device rows "pending device campaign"; no device listed or contacted. |
| VI Evidence Over Assertion | Pass: run-check attestations; named-reason package and device-row checks. |
| VII Native, Accessible UI | Pass: labelled panel buttons, VoiceOver summary, Dynamic Type; no segmented picker. |
| VIII Public APIs, Privacy | Pass: public Apple APIs; no network or tracking symbol (E-14). |
| IX Bounded Untrusted Input | Pass: undeclared controls refused before the core; malformed saves refused (G09-08). |
| X Licensing and Provenance | Pass: every file written here; no third-party code or data. |
| XI One App, Stable Identity | Pass: products linked into the one app; a candidate; no target, bundle id or scheme. |
| XII One Purchase, No Ads | Pass: premium through the shared entitlement gate; no store code in the experience. |
| XIII Code-Driven Visuals | Pass: the 19 pinned sources; screenshots only from the renderer. |

ADR references: ADR-0009 (the unified app: one target, experiences registered inside it, candidates before X gates),
ADR-0010 (constitution 2.0.0), ADR-0003 (package boundaries: pure logic in `Packages/VisualCore`, GPU and UIKit in
`Packages/VisualCoreRendering`; D4 and D5 stay in the app's test targets because they need the app module and
XCUITest), ADR-0002 (the render-host seam the presenter draws through).

## Architecture and call flow

```text
ExperienceRegistry.candidates (debug, -vcCandidates)
launcher ──(entitled?)──► ExperienceShell<PolarWaveglassPresenter>   (not entitled → paywall, no frame)
                               │  core: PolarWaveglassExperienceCore (R03-G09-08, CPU truth, schema 2)
                               │  setup: WarmProgramSet.warm(17 programs) ─► LitEffectSlot.setUpAgain
                               │  draw(core, tier, context, frame):
                               │    follow(core) ─► refreshScene: TierSnapshotCache ◄─ PolarSceneCache
                               │                                    (LevelSceneCacheSlot, PolarWaveglassSceneCompiler)
                               │    slot.dropIfLevelChanged ─► makeEffect(level, setting, drawTier, palette)
                               │    slot.syncMesh / syncTier / syncOrbit  (B1)
                               │    lit.setReduceMotion / setHighlight / setClues / setBeat / setCelebration
                               │    slot.renderNoting ─► PolarWaveglassLitDrawing (fallback: …GeometryDrawing)
                               │  describe(core) ─► PuzzleSummaryText.compose ─► port summary, guide
                               │  makeControls ─► PuzzlePanelScaffold + HostedUIView(SingleViewHost(InputView))
                               │  pointer ─► PolarWaveglassInteraction ─► deliver ─► PuzzleMessenger ─► port.send
                               │  probes(core) ─► PolarWaveglassFrameProbes.frameProbes (only if probesAllowed)
verify_experiences.py ──► scenario-manifest.json ◄── ArchivedScenarioBuilder<PolarWaveglassScenarios> (D1 fail)
check_package_manifest.py ──► docs/apps/polar-waveglass/package-manifest.json (sha256, curriculum digest, 19 pins)
check_device_rows.py ──► docs/apps/polar-waveglass/device-rows.json (PW-D1 … PW-D8, pending)
```

Data flow of one move: a panel button or a touch sweep becomes `PolarWaveglassAction.step(control:
"lens<i>.<dial>", direction:, tick:)` in `PolarWaveglassInteraction`; the presenter maps it to `polar.<dial> [i, d]`
(`control(for:)`) and sends it through the port; the engine validates it against the 14 declared controls, stamps the
step index and calls `apply` on the core; the core's session runs `PolarWaveglassPlay.apply` (refusal order
`levelEnded`, `staleTick`, `unknownControl`, `badDirection`, `fixedDial`, `budgetExhausted`); the next frame reads the
new setting, compiles nothing when the key is cached, and draws.

### Context lifecycle

`setup(context)`: `WarmProgramSet.warm` compiles the 17 lit programs through the registry's program cache; the slot
sets its effect scene up again (or makes it when a snapshot is already known). `draw`: the five B1 steps, the
uniforms, `renderNoting`. `resize`: forwarded to the slot. A memory warning: `shedCaches` drops the kept tiers of the
`TierSnapshotCache` and the cache slot. `teardown(context)`: the effect scene is torn down (every buffer, program and
target, the fallback's too), the warmed programs are released, the drawing is dropped; a later `setup` or frame makes
it again. A lost context (fault F001/F026, F021/F046) is the same teardown then setup.

### CPU / renderer isolation

Rules and digests never read pixels; the digest covers the level id, the play fingerprint, the aided flag, the
progress and the kept solutions only. Probes are colour classes the runner reads at two backdrop points (every
palette's backdrop channel at most 0.05). The rim shimmer (frame-index beat, held at 0 under Reduce Motion by
`PolarComfortMapping.beat`), the solved gain, bead colours, the frosted shards' red and the celebration are
presentation only. A tier change changes the look, never the digest (E-13).

### Numeric stability

All game numbers are integers: radii r(j) = base + Σ amplitude · C[(petals · j − twist) mod 24] with the pinned
integer cosine table of `CyclicProfile` (scale 16), twists on the ring of 24, petals and amplitudes stepped in their
sorted allowed lists through `RingTurns.stepped`; ticks are the engine's step index; scenario values are whole
numbers (a fraction is refused `r03-g09.not-whole` before the play); `drawTier(lookCount:)` clamps the tier. Floats
appear only in the drawing (uniforms, the shimmer phase), which no digest or probe value reads.

### Fail-closed paths

A `setup` or `draw` error goes to the shell's failure view (E-11); a lit program or part failure sets
`fallbackReason`, releases the lit GPU objects and switches to `PolarWaveglassGeometryDrawing` (no probe, digest
unchanged, guide note while clues are on via `PolarComfortMapping.notice`); an undeclared control or a value count or
range outside the declaration is refused by the engine before the core; a non-whole value is refused
`r03-g09.not-whole`; a missing or unreadable catalog makes `prepare` throw; a broken scenario script makes
`manifest(for:)` nil and the scenario tests fail; a missing manifest scenario, a changed hashed file or a device row
with a result fails its check by name; a lift's check that cannot find what it checks reports a problem, never a pass.

## Package dependency graph

```text
VisualCoreExperience ◄── PolarWaveglassCore ◄── PolarWaveglassScene ◄── PolarWaveglassExperience
        ▲  (D1)                                       ▲                     │  ├──► VisualCoreRendering, VisualCoreUI
VisualCoreTestSupport (D2, D3) ◄── PolarWaveglassSceneTests                 │  └──► VisualCoreExperienceHost (new)
                                   PolarWaveglassExperienceTests ───────────┴──► VisualCoreExperienceHost (new)
App target VisualCore ──► PolarWaveglassCore, PolarWaveglassScene, PolarWaveglassExperience (project.yml, new)
VisualCoreTests (D4) and VisualCoreUITests (D5): app test targets, no package edge
```

The only package edges added are the two `VisualCoreExperienceHost` products (iOS condition) on
`PolarWaveglassExperience` and `PolarWaveglassExperienceTests` (research R7), as Phase Prism's at R03-G08-10. No new
package or target; the conformance needs no edge (R10). D1 lives in VisualCoreExperience (already a dependency of
every round-three Scene target), D2 and D3 in VisualCoreTestSupport (already a dependency of every SceneTests target).

## XcodeGen links

`project.yml`, app target `VisualCore`, after the Phase Prism entries (line 378):

```yaml
      - package: ExperiencesRound03
        product: PolarWaveglassCore
      - package: ExperiencesRound03
        product: PolarWaveglassScene
      - package: ExperiencesRound03
        product: PolarWaveglassExperience
```

Then `xcodegen generate` (the new UI test folder `Apps/VisualCore/Tests/UI/PolarWaveglass/` and the two new app test
support files run nothing without it). `scripts/test_scripts.py`'s linked-products list changes in the same commit.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g09-10-implementation-lock-and-device-read/
├── spec.md, checklists/   # specify, clarify
├── plan.md                # this file
├── research.md            # R1 … R11, the copy check
├── data-model.md
├── quickstart.md
├── contracts/api.md
└── tasks.md               # /speckit-tasks (not created here)
```

### Source code, file ownership and agents (one writer per file; shared files lead-only)

Paths `PolarWaveglass/…` and `PhasePrism/…` are under `Packages/ExperiencesRound03/`. File names of the lifts are
proposals; an agent never folds its extension into an existing shared file (those are lead-only).

```text
Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Open.swift            (new, wave 1, agent B: D1)
Packages/VisualCore/Tests/VisualCoreExperienceTests/ScenarioScriptOpenTests.swift      (new, wave 1, agent B)
Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks+Open.swift    (new, wave 1, agent C: D2, D3)
Packages/VisualCore/Tests/VisualCoreTestSupportTests/ArchivedScenarioChecksOpenTests.swift   (new, wave 1, agent C)
PolarWaveglass/Scene/PolarWaveglassScenarios.swift, PolarWaveglassSchemaExample.swift,
  PolarWaveglassExperienceCore+QualityTier.swift                                     (new, wave 1, agent D)
PolarWaveglass/SceneTests/PolarWaveglassScenarioTests.swift                           (new, wave 1, agent E)
docs/apps/polar-waveglass/device-rows.json, device-campaign.md                        (new, wave 1, agent F)
Apps/VisualCore/Tests/Unit/CandidateRegistrationChecks.swift,
  PolarWaveglassCandidateTests.swift                                                  (new, wave 1, agent G: D4)
Apps/VisualCore/Tests/UI/PuzzlePanelUI.swift, UI/PolarWaveglass/PolarWaveglassUITests.swift  (new, wave 1, H: D5)
PhasePrism/Scene/PhasePrismScenarios.swift                                       (wave 2, agent B: D1 adoption)
PhasePrism/SceneTests/PhasePrismScenarioTests.swift                              (wave 2, agent C: D2, D3 adoption)
PolarWaveglass/Experience/PolarWaveglassPresenter.swift, PolarWaveglassExperience.swift  (new, wave 2, agent D)
Apps/VisualCore/Tests/Unit/<eight earlier>CandidateTests.swift                   (wave 2, agent G: D4 adoption)
Apps/VisualCore/Tests/UI/<eight earlier>/<Game>UITests.swift                     (wave 2, agent H: D5 adoption)
PolarWaveglass/ExperienceTests/PolarWaveglassPresenterTests.swift, PolarWaveglassShellTest.swift (new, w3, E)
PolarWaveglass/ExperienceTests/PolarWaveglassFaultTests.swift                    (new, wave 3, agent F)
PolarWaveglass/scenario-manifest.json, docs/apps/{polar-waveglass,phase-prism}/package-manifest.json (lead, generated)
Packages/ExperiencesRound03/Package.swift, project.yml, Apps/VisualCore/App/ExperienceRegistry.swift,
  Apps/VisualCore/Tests/Unit/AppModelTests.swift (synthetic id → r03-g10)                    (lead A)
Catalog/registrations.json, Catalog/experiences.json (via build_catalog.py), the fixture catalog copies   (lead A)
Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift (registrations list)            (lead A)
scripts/check_package_manifest.py (one row), scripts/release_check.py (two steps, chunk n9),
  scripts/polar_waveglass_regression.py (presenter run, package part), scripts/test_scripts.py           (lead A)
docs/api/visualcore-public-api.txt, README.md, Packages/VisualCore/README.md, docs/automatedtesting.md   (lead A)
```

**Agent rules:** at most ten at once (seven here: B … H); each drafts in `scratchpad/g0910/<letter>/` against
contracts/api.md and hands over whole files; a wave-2 or wave-3 task is the same agent continued (SendMessage) or a
fresh one with the same letter's files; agents never build, commit, push or run heavy tests; the lead installs each
file, builds, generates the manifests, runs every check in the foreground (< 540 s each), retests every agent result
before a task is ticked, and commits with explicit paths. Agents' files are scanned for e-mail-like strings, UUIDs and
absolute paths before commit.

## Agent split

| Wave | Agent | Files | Hands over |
|---|---|---|---|
| 1 | B | D1 and tests | the open-ended Failure analog, played next to a copy of Phase Prism's `fail()` |
| 1 | C | D2, D3 and tests | open Failure-row and injection checks on `CounterGame`, PP's issue texts |
| 1 | D | Polar scenarios, probes, schema example, opt-in | the game's moves (research R3a) |
| 1 | E | Polar scenario tests | replay twice, counts, size, titles, example, C1, C2, D2, D3 use |
| 1 | F | device rows and campaign | PW-D1 … PW-D8 |
| 1 | G | D4 and Polar candidate tests | `.candidate` subject for `r03-g09.polar-waveglass` |
| 1 | H | D5 and Polar UI test | panel prefix "pw.", witness by buttons |
| 2 | B, C | Phase Prism adoption of D1; of D2, D3 | thinner scenario and test files |
| 2 | D | Polar presenter and entry point | on the installed shared pieces |
| 2 | G, H | eight candidate tests on D4; eight UI tests on D5 | names and counts unchanged |
| 3 | E, F | presenter and shell tests; fault tests | |

The lead installs wave 1's shared lifts (B, C), proves them on the host and commits before any adoption; Phase
Prism's adoption is installed alone and its manifest, scenario tests and presenter suites are proved; the Polar
manifest is generated only after the eight earlier manifests are proven byte-identical. The lead runs every Spec Kit
step (tasks, analyze, implement, converge) itself.

## Host SwiftPM commands

```bash
swift test --package-path Packages/VisualCore --filter \
  'ScenarioScriptOpen|ArchivedScenarioChecksOpen|ArchivedScenarioChecks|ScenarioScriptOrder|ScenarioScriptPairs'
UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismScenario
git diff --exit-code -- Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json
UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 --filter "$EIGHT"
git diff --exit-code -- Packages/ExperiencesRound03/*/scenario-manifest.json        # the eight earlier manifests
UPDATE_SCENARIO_MANIFEST=1 swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassScenario
swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassScenario
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'           # CI half a
swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix|PrismSymphony|RippleClockwork'  # b
swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism|PolarWaveglass'             # CI half c
swift test --package-path Packages/VisualCore
```

`$EIGHT` is the one string `HarmonicHelixScenario|RippleClockworkScenario|PrismSymphonyScenario|
HarmonicArchipelagoScenario|ColorAlchemySpiresScenario|GradientLocksmithScenario|BesselFountainScenario|
PhasePrismScenario` (no spaces; under run-check one argv element, and the eight manifest paths written out in
tasks.md). The last four are CI's halves a, b, c (`.github/workflows/ci.yml:290-299`; Polar Waveglass is already in
half c) and the VisualCore host run; each runs in its own foreground call, never with a trailing `&`.

## Simulator matrix

| Run | sim-27.2 | sim-26.5 |
|---|---|---|
| Polar presenter, shell and fault tests (`regression --only sim27` / `sim26`) | yes | yes |
| Polar memory (`PolarWaveglassPresenterMemoryTests` with `PolarWaveglassMemoryTests`, isolated) | yes | no |
| Phase Prism presenter and fault suites (D1 adoption, probe equality with the before references) | yes | yes |
| App D4/D5 pass before linking: build-for-testing, eight candidate suites, UI chunks `k4` … `n8` | yes | no |
| App after linking: Polar candidate, AppModelTests, eight candidate suites, UI `n9`, `n5` … `n8` | yes | no |

Simulators are chosen by runtime (`sim-27.2`, `sim-26.5`), never by an identifier. iOS 26 runs for the package here
because the gate packages for a device campaign (as R03-G07-10 and R03-G08-10 did); system accessibility audits wait
for devices (`VC_RUN_AUDITS` unset).

## Deterministic fixture format

ScenarioManifest schema 1: `controls` (the core's 14 declared controls), `experience` `r03-g09.polar-waveglass`,
`kind` "game", `round` 3, `scenarios` [{`name`, `seed` 0, `entries` [{`steps`, `action` {`control`, `values`},
`result`, `digest`}], `expect` {`outcome`, `digest`, `probes`}}]; keys sorted, LF, two-space indent; every
expectation reached by play, never written by hand; no path, UUID or clock value. Package manifest schema 1:
`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` (19), `schema`.

## Device automation prepared but disabled

The rows name the runner's scenarios and the campaign's procedures; `python3 scripts/migration_ledger.py
guard-device` refuses every device step until ImplementationLock-100; nothing installs, launches or lists a device;
every row is "pending device campaign" on D1, D2, D3 in that order (D3 stays on iPadOS 26.5); signing, trust and
unlock are owner steps (BLOCKED_OWNER_ACTION when the campaign starts). The runner's device mode is not invoked;
`verify_experiences.py` runs only `--dry-run` and `--audits` here.

## Memory budget

The presenter holds one lit drawing (one level, one tier: at most 4 lenses, 12 gates, 24 shards by the format, 17
programs), the `TierSnapshotCache` of the shown tier plus kept tiers (dropped to the shown one on a memory warning),
one `PolarSceneCache` and the UIKit views. Bounds: the R03-G09-09 isolated footprint of 16 MB (12 cycles measured
there at +49,152 bytes); growth under 2 MiB over 12 open/close cycles (`PresenterChecks.memoryCycles`, isolated key
`TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1`); zero live GL objects after teardown and after a memory warning then
close; the save at most 51,747 of 65,536 bytes; the manifest < 4 MiB. The largest curriculum scene (pw-095, 18,838
vertices at detail row 0) bounds one level's mesh. On D3 no number is claimed (PW-D2, PW-D3).

## Compile and test plan (run-check names, gate R03-G09-10)

`python3 scripts/migration_ledger.py run-check --gate R03-G09-10 --name <name> -- <argv>`, one argv per name (no
shell, no `&&`; an environment switch as `env NAME=1 …`; a rerun takes a numbered suffix). In this order:

1. Setup: `duplicate-check` (`test ! -e …` over the presenter, scenarios, package-manifest and device-row paths),
   `api-before`; `baseline`, `scenarios-before` (the eight manifests), `pp-manifest-before`,
   `pp-scenario-texts-before`, `adopters-before-sim27`, `adopters-before-sim26` (Phase Prism presenter and fault
   probes); then, after those simulator runs, `app-tests-before`, `xcodegen-before`, `app-build-for-testing-before`,
   `app-unit-adopters-before`, `app-ui-adopters-before-a`, `app-ui-adopters-before-b` (D4/D5 references).
2. Shared: `shared-host` (D1 … D3 suites with the existing order, pairs and checks suites), `api-baseline`
   (`check_public_api.py --update`, then the check), `api-documented` (`check_documented_api.py --sources
   Packages/VisualCore/Sources`), `vc-host` (VisualCore host). No VisualCoreRendering change, so no
   `shared-rendering`.
3. Earlier games: `adopt-phase-prism-host`, `adopt-phase-prism-manifest-write`, `adopt-phase-prism-manifest`,
   `pp-manifest-after`, `pp-scenario-texts-after`, `adopt-phase-prism-sim27`, `adopt-phase-prism-sim26`,
   `adopt-phase-prism-package-delta`, `adopt-phase-prism-package-write`, `adopt-phase-prism-package`;
   `earlier-manifests-write`, `earlier-manifests` (regenerate the eight manifests, `git diff --exit-code`); then
   D4/D5 in their own app pass before Polar Waveglass is linked: `xcodegen-d45`, `app-build-for-testing-d45`,
   `app-unit-adopters`, `app-ui-adopters-a`, `app-ui-adopters-b` (or `app-ui-adopters-<key>` per chunk),
   `app-tests-after`.
4. Polar host: `package-deps` (`swift build --package-path Packages/ExperiencesRound03` after the two edges, with
   the Scene files installed), `regression-settings` (the script tests of `polar_waveglass_regression.py`'s new
   settings, before any simulator run that uses them).
5. Simulator (package): `sim27-presenter`, `sim26-presenter` (`polar_waveglass_regression.py --only sim27` /
   `sim26`, now with the presenter run), then `memory` (`--only memory`, alone).
6. Scenarios: `host-scenarios-write`, `host-scenarios`, `host-scenarios-rewrite`, `host-scenarios-identical` (the
   new manifest staged first, so `git diff --exit-code` compares the rewrite with it).
7. App: `xcodegen`, `real-catalog` (`swift test --package-path Packages/VisualCore --filter Catalog`),
   `xcodegen-2`, `app-build-for-testing`, `app-unit` (`VisualCoreTests/PolarWaveglassCandidateTests`,
   `VisualCoreTests/AppModelTests` and the eight `VisualCoreTests/<Game>CandidateTests` again, now with Polar
   Waveglass registered), `app-ui` (`VisualCoreUITests/PolarWaveglassUITests`), `app-ui-adopters-linked` (UI-B,
   chunks `n5` … `n8`); then `runner-plan` (`verify_experiences.py --only r03-g09.polar-waveglass --runtime 27
   --dry-run`) and `content-audit` (`verify_experiences.py --audits`).
8. Scripts: `package-manifest-row`, `package-manifest-write`, `package-manifest`, `regression-package`
   (`--only package`), `device-rows`, `device-rows-tests`, `release-steps` (`release_check.py --only
   package-manifest-r03-g09 device-rows-r03-g09`), `no-device-claims`, `script-tests` (or `script-tests-a`, `-b`,
   `-c` by `-k`: `__main__.[A-L]*`, `__main__.[M-Z]*`, `tool_tests_*`; alone, no run-check or tick meanwhile).
9. Gate close: `polar-waveglass-regression-host`, `polar-waveglass-regression-stills` (sim27, sim26, memory and
   package from steps 5 and 8 when the game's files are unchanged since); `phase-prism-regression`,
   `fountain-regression`, `locksmith-regression`,
   `spires-regression`, `archipelago-regression`, `prism-regression` (Prism Symphony), `ripple-regression`,
   `helix-regression` (`--only host`); `helix-package`, `ripple-package`, `prism-package`, `archipelago-package`,
   `spires-package`, `locksmith-package`, `fountain-package`, `phase-prism-package`; `ci-local-a`, `ci-local-b`,
   `ci-local-c`, `vc-host-all`; `api-final`, `api-documented-final`; `reference-1`, `reference-2` (`release_check.py
   --only` the two chunks of the seven reference steps); `app-build-for-testing-2`, `app-unit-2`, `app-ui-2` only if an
   app-linked source changed after `app-ui`; `docs` (`validate_docs.py`), `docs-steering` (`validate_autocreator.py`);
   then `catalog-check` (`build_catalog.py --check`) last; `prepush_scan.py` before every push; `gh run list` between
   steps.

## Pre-mortem: Wave mathematics visual complexity

*Failure imagined:* the candidate's first frame in the app is blank or stutters on pw-095 (the largest scene)
because the rim's sum of angular wave modes r(j) = base + Σ amplitude · C[(petals · j − twist) mod 24] over up to 4
lenses, sampled at 24 spokes and swept between them, the thin-film disk following the relative radius ρ, the
travelling rim shimmer, gold, amber and red-tinted crest beads, cyan gates, frosted shards turning red when crossed,
lens centres with pointers, highlight and clue variants, the celebration and 17 programs exceed the frame budget at
tier 0, and the probe passes anyway. *Causes guarded against:* rim meshes rebuilt every frame (the presenter caches
the compiled scene by snapshot key; the shimmer is a uniform beat, not a remesh; a setting change is handed over with
`update(setting:)`); a shader compiled on the first interactive frame (all 17 warmed in `setup`); probes read from
the core instead of the frame (colour classes at backdrop pixels, every palette's backdrop channel at most 0.05, none
on the fallback, none before a lit frame); the tier ignored (`drawTier(lookCount:)` passed to the drawing; the
R03-G09-09 golden frames per tier and 44 parity pairs within 2/255); a glow mistaken for a rule (no digest reads the
shimmer, gold or red; crests and windows are integer facts of the core); interference artefacts between modes (the
integer cosine table and whole twist steps make every frame's geometry a function of the integer setting, so two
equal settings draw equal rims). *Residual risk:* real frame pacing and thermal state on D1–D3, which only PW-D2 and
PW-D3 can measure after ImplementationLock-100; the scope of D4 and D5 (sixteen earlier app test files), contained by
unchanged test lists and one run of each existing chunk.

## Complexity Tracking

None: no constitution deviation.

## Analysis amendment log (2026-12-22)

`/speckit-analyze` read every artifact against the tree at `944998768`; each finding was fixed in the artifacts.

- A1 (high, wrong command): the script-test fallback by `-k '__main__.[A-L]*'` / `'[M-Z]*'` missed the 325 tests
  `_collect_tool_tests` imports from `scripts/tests/test_*.py` (ids `tool_tests_test_<tool>.<Class>.<method>`); the
  two parts held 557 and 468 of 1,350. T-041 now runs three disjoint parts (`-k 'tool_tests_*'` the third) whose
  "Ran N" sum must equal the full count; the lesson cites T-041, not T-050.
- A2 (medium, coverage): the eight D4 adopters were run only before Polar Waveglass was registered (T-019), yet
  their catalog assertions read `ExperienceRegistry.candidates`. T-034's `app-unit` reruns them with Polar
  registered and adds one UI-B run (`app-ui-adopters-linked`); T-019 stays as the isolated D4/D5 proof.
- A3 (medium, underspecified): D4's `Subject` gains `displayName`, `gateCode`, `checksCatalogFlags` and an optional
  `freshDigest`. The eight files' messages name their game and gate. Only Phase Prism checks the fresh digest and
  Harmonic Helix has no catalog-flags check, so each adopter keeps exactly its assertions (T-015, T-016, contract).
- A4 (medium, wrong literal): T-022's D3 codes are the recorded full codes `action.rule.r03-g09.not-whole` and
  `action.rule.r03-g09.unknownControl`, as D2's `action.rule.r03-g09.budgetExhausted`. The spec's `r03-g09.<x>`
  is shorthand (Clarifications Q2 note).
- A5 (medium, underspecified): the presenter's panel identifiers are fixed: `pw.choose-lens.<i>` ("Choose Lens
  <i + 1>"), `pw.choose-dial.<dial>`, `pw.picked`, `pw.lens.<i>`, `pw.step-minus`, `pw.step-plus`, plus the
  scaffold's `pw.commit`, `pw.moves`, `pw.status`, `pw.message` and `pw.guide.text`. pw-001 is solved by
  `pw.choose-lens.0`, `pw.choose-dial.twist`, `pw.step-minus` twice, `pw.commit` (T-023, T-024, T-033, contract).
- A6 (medium, consistency): §Compile and test plan lists every run-check name of tasks.md in task order (the
  before and after records of steps 1 and 3, the D4/D5 app pass in step 3, step 7 after linking, the split Polar
  regression and `api-final` in step 9). §Simulator matrix shows the two app passes.
- A7 (low): convention on candidate lists. Linked products go with `project.yml` (T-030) and `RealCatalogTests` with
  `registrations.json` (T-031), with no push between.
- A8 (low): line anchors. AppModelTests' comment is 136–138. The linked-products round-three part is 1800–1818
  (append after 1818).
- A9 (low): T-025 uses Phase Prism's 20 fault-test names (`everyFaultCaseIsNamedOnce`, `<kind>F0aaF0bb`).
- A10 (low): US2's dry run plans the id (the runner's nine standard scenarios, R03-G08-10 A21); the 141 are asserted
  on the host.
- A11 (low): Polar Waveglass hashes 84 files (74 tracked + 10 new; no tutorial file), not "about 85".
- A12 (low): SC-003's memory bounds are iOS 27.2's (the isolated memory part).
- A13 (low): `pp-manifest-after` records the digest compared with `pp-manifest-before`. The Phase Prism texts are
  compared as normalized templates.
- A14 (low): T-004 runs after T-003's simulator runs (one app lane), with `xcodegen-before` first.
- A15 (low): D3's `counts` are keyed by the fault-kind texts. T-022's pw-001 end-move check names
  `polar.twist [0, -1]`.
- A16 (low): T-057 needs T-040 and T-046 too. T-032 names Phase Prism's candidate-era test names (`c8e420fd7`).
  `build_catalog.py` writes the fixture copies.
- A17 (low): D5 builds on `AppUITestSupport.swift`, and the contract lists T-017's helper set. Constitution row III
  names thread ownership.
- A18 (checked, no change):
  - Test and environment names: `POLAR_WAVEGLASS_MEMORY_ISOLATED` (PolarWaveglassMemoryTests.swift:19, 111),
    `TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1`, `test_the_settings_have_no_presenter_run_and_no_package_part`
    (test_scripts.py:6435). UI chunks `k4` … `n8` with `n9` unused; UI-A and UI-B split them correctly.
  - Line anchors: `AppModelTests.swift:139`; RealCatalogTests registrations 217–232; `candidates` (registry 219);
    project.yml 374–378.
  - Package.swift: Polar's Experience targets lack `VisualCoreExperienceHost` (119–163).
  - Polar code: the refusal order (Play 75–89); `tick: Int?` (222); `PolarCodes.codePrefix`; `qualityTier` and
    `qualityTiers` 4; `probeValues`; `programOrder` 17; `LitFallbackReporting` (693); the 19 pins (68) and the
    PIN_TABLE decoys (190, 268).
  - Curriculum: digest field and facts of pw-001 … pw-005; the Failure end settings were recomputed.
  - Phase Prism: `fail()` 485–505; tests 213–262 and 265–328; line counts.
  - Ledger and scripts: the six open device tasks; CI halves a, b, c; the script failures quoted in the spec.
  - Game identity: one mechanic and one shader signature, unchanged.
  - Devices: none before ImplementationLock-100, D1 → D2 → D3, D3 stays on iPadOS 26.5.
  - Money: no ads, tracking or store code.
- A19 (prerequisite, 2026-12-22): R03-G09-09 was recorded pass after the analysis (`fed5b9bab`, ledger
  2026-12-22T18:12:26Z), so T-001's prerequisite holds; spec "Prior completions" now says so.
- Coverage: FR-001 T-030; FR-002 T-020, T-023, T-026; FR-003 T-020, T-030, T-032; FR-004 T-023, T-024, T-029;
  FR-005 T-021, T-022, T-025, T-027; FR-006 T-031; FR-007 T-036; FR-008 T-028, T-036, T-037; FR-009 T-038; FR-010
  T-039; FR-011 T-030, T-032 … T-034; FR-012 T-005 … T-019, T-043, T-047. SC-001 T-034; SC-002 T-027; SC-003
  T-029; SC-004 T-037; SC-005 T-039; SC-006 T-013, T-014, T-019, T-034, T-039, T-042, T-043; SC-007 T-044; SC-008
  T-040. 12/12 FR, 8/8 SC; no constitution conflict; one high finding (A1), fixed. Re-run after the amendments:
  no blocker.
