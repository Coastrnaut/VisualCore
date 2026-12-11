# Implementation Plan: R03-G08-09 — Phase Prism: Unit, integration, simulator and shader regression

**Branch**: `r03-g08-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-11 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g08-09-unit-integration-simulator-and-shad/spec.md` (both
Clarifications sessions of 2026-12-11).

## Summary

The feature adds the regression that guards Phase Prism and adds no rule and no visual. It is written on the shared
regression pieces of R03-G02-09 … R03-G07-09 unchanged (the pieces Bessel Fountain used at R03-G07-09). Whether a
body of Phase Prism's planned regression files would be a copy of one of the seven earlier games' is decided by the
round-three copy check (research D11). It found two bodies that Phase Prism would otherwise copy a fourth time, so
they are lifted into VisualCoreTestSupport before the wave and adopted by the three games that wrote them (Color
Alchemy Spires, Gradient Locksmith, Bessel Fountain), with every pinned result unchanged byte for byte (FR-012):

- **Q1:** `extension ParityGrid` (`ParityTierPairs.swift`): `pair(slot:tier:tierCount:)`,
  `everyPair(slots:tierCount:)`, `pairs(_:tierCount:slot:tier:)`, `tierCases(representatives:in:tiers:name:make:)`,
  the class × tier parity bookkeeping of the three games' LookParity suites.
- **Q2:** `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` (several vertex stages in one call) and
  `GoldenFrameSuite.programs(count:name:)`, the two-stage shader-source body of the three games' GoldenFrame suites.

- **Prism Core:** `PrismRegression.check(catalog:digest:)` and `check(entry:)` (parts witness, budget, fewest,
  moves, unique, target, digest) on the shared `RegressionCheck` and `RegressionCheck.replay`.
- **Prism Scene:** `PrismGolden.frames` (21) on the shared `GoldenFrameSet`.
- **Prism tests:** golden frames, 32 parity class × tier pairs (8 surface part classes × 4 tiers; 18 new grids),
  20 shader pins, a 12-checkpoint session on pp-001, 12 memory cycles, save and kept-solution alterations, tier
  independence, witness replay through the experience core.
- **Script:** `scripts/phase_prism_regression.py` (settings only) and its script test class on the shared
  `GameRegressionScriptCase` mixin.

All names below that do not yet exist in the tree are proposals; final names and argument labels are settled at
implement and recorded in research.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency); GLSL ES 3.00 (unchanged, pinned only); Python 3 standard library.

**Primary Dependencies**: `PhasePrismCore` gains `VisualCoreExperience` (pure, acyclic; the same edge Bessel
Fountain's Core took at R03-G07-09; today `PhasePrismCore` depends only on VisualCoreMath and VisualCoreSimulation,
and `PhasePrismCoreTests` already has VisualCoreTestSupport and VisualCoreExperience). `PhasePrismSceneTests` and
`PhasePrismExperienceTests` already depend on VisualCoreTestSupport and VisualCoreExperience; the Experience test
target gains `resources: [.copy("Fixtures")]` (it has none today). No earlier game's target changes.

**Storage**: `PhasePrism/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, schema 1,
written only with `VC_WRITE_GOLDENS=1` (data-model.md).

**Testing**: Swift Testing on the macOS host (`swift test`) and on sim-27.2 / sim-26.5 through
`scripts/xcodebuild_package.py` (the regression runner's simulator parts, as Bessel Fountain did); stills with
`scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.

**Target Platform**: iOS 26+ (the app), macOS host tests for Core and Scene.

**Project Type**: mobile app (one app; experience R03-G08 in package `Packages/ExperiencesRound03`).

**Performance Goals**: each host test under 10 s, measured serially and locally (never asserted on CI); each
simulator run under 540 s. The 100 re-solves run on the host at the solver's default budget (4,000,000 visited nodes
per level).

**Constraints**: no clock, random source or network; regeneration only with the switch; no rule, level, save or look
change; the earlier games' fixtures, pins and script output byte-identical.

**Scale/Scope**: 100 levels; 21 golden frames; 32 parity pairs; 20 shader pins; 12 checkpoints; 12 memory cycles.

**Unknowns**: none blocking (spec clarifications 1–5, research D1–D11).

## Architecture (text diagram)

```text
                       Packages/VisualCore                                Packages/VisualCoreRendering
  VisualCoreExperience: RegressionFailure, RegressionCheck(+replay),   VisualCoreRendering: GoldenFrameRender,
                        GoldenFrame, GoldenFrameSet, PuzzleExperience   ParityScene, ParityRun, StillProbe,
                        Core, PuzzleSessionGame                         RenderMemoryCycle, PuzzleMemoryCycles,
  VisualCoreTestSupport: RegressionFixtures, GoldenManifest,            ProcessMemory
                        GoldenFrameSuite, ShaderSourcePins,
                        SessionTranscript, SessionCheckpoint,
                        ParityGrid, FootprintCycles, CoreDriver,
                        RegressionExpect, TierChecks, RegressionCurriculum,
                        PuzzleSaveAlteration, PuzzleSessionScript,
                        PuzzleSessionHosting, PuzzleSessionTestHosting
                                   ▲                                              ▲
  PhasePrismCore ── PrismRegression ─► RegressionCheck            (new product edge: VisualCoreExperience)
  PhasePrismScene ─ PrismGolden ─────► GoldenFrameSet             (edge exists since R03-G08-07)
  PhasePrismCoreTests ──── PhasePrismRegressionTests ─► RegressionExpect, RegressionCurriculum
  PhasePrismSceneTests ─── PhasePrismGoldenTests ─────► PuzzleSaveAlteration, CoreDriver.witnessRun, TierChecks
  PhasePrismExperienceTests ─┬─ GoldenFrameTests ─► GoldenFrameSuite, GoldenManifest, ShaderSourcePins,
                             │                      GoldenFrameRender (PhasePrismLitDrawing, no glow)
                             ├─ LookParityTests ──► ParityScene, ParityGrid.inspect, PrismShading (CPU twin)
                             ├─ SessionTests ─────► PuzzleSessionScript, SessionTranscript, CoreDriver
                             │                      (PhasePrismInputView, PhasePrismGuideView, lit drawing)
                             └─ MemoryTests ──────► PuzzleMemoryCycles, RenderMemoryCycle, FootprintCycles
  scripts/phase_prism_regression.py ─► scripts/experience_regression.py (Settings.for_game) ◄─ seven earlier games
```

## Call and data flow

1. **Catalog (host, Core):** `PrismCurriculum.load()` → for each `PrismCurriculumEntry`: `RegressionCheck.replay`
   of `PhasePrismReplay.actions(for:)` (built from the stored target and moves; ticks 1 … n, commit at n + 1) on a
   fresh `PhasePrismPlay(level:)` → outcome `solved`, `moves` == `moveCount`, setting == `target`; then
   `PhasePrismSolver.solve(level, start: nil, budget: defaultBudget)` → `solved` / `trivial` witness compared with
   the stored moves, `moveCount`, `changedVariables`, `solutionCount` 1 and target; the digest against the pin
   `eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279` → sorted `[RegressionFailure]`.
2. **Core witness (host, Scene):** `PhasePrismExperienceCore.prepare(seed: 0)` driven by `CoreDriver.witnessRun`:
   `level.open`, then per stored move `prism.phase [chamber, direction]` or `prism.harmonic [packet, direction]`,
   then `play.commit` → solved with the moves spent exact; `TierChecks.problems` over tiers 0 … 3.
3. **Golden frames (simulator, Experience):** `PrismGolden.frames` → per frame `PhasePrismLitStillTests.entry` and
   `drawing(entry, setting: entry.target, tier:)` → `setBeat(0)`, `setClues(false)` → `GoldenFrameRender.run`
   (256 × 256 RGBA) → SHA-256 → `GoldenManifest.checkOrWrite` against `Fixtures/golden-frames.json`; with
   `VC_WRITE_STILLS` the PNGs land in `docs/apps/phase-prism/stills-golden/ios27|ios26`.
4. **Shader pins (simulator):** `PhasePrismShaders.expanded(_:named:)` of the 2 vertex stages and the 18 fragment
   programs → SHA-256 → `ShaderSourcePins.check`.
5. **Session (simulator):** input view events → interaction outputs → `ExperienceAction`s on the core → drawing and
   guide panel updated → `SessionCheckpoint` (core digest, 128 × 128 frame digest, accessibility value) →
   `SessionTranscript.checkOrWrite` against `Fixtures/session-transcript.json`.
6. **Memory (simulator, own process):** 12 × (prepare, lit drawing cycle, geometry drawing cycle) →
   `FootprintCycles.recordMessages` with the bound applied only under `PHASE_PRISM_MEMORY_ISOLATED=1`.
7. **Command:** `phase_prism_regression.py` → shared `experience_regression.main` → one summary line per part.

## Decisions (ADR style; detail in research.md)

- **D1 (accepted):** parity bound 2/255 per channel (the R03-G08-05 bound of `PhasePrismLookParityTests`).
- **D2 (accepted):** five catalog alteration kinds on in-memory copies (host, Core); save byte and kept solution
  through the R03-G08-08 checked restore (host, Scene); golden frame and shader source on the simulator.
- **D3 (accepted):** witness replay on the shared `RegressionCheck.replay` with the game's own ticks passed through
  (a fresh play has `lastTick` 0 and refuses tick 0 as `staleTick`).
- **D4 (accepted, clarify 1):** golden set pp-001, pp-021, pp-041, pp-061, pp-081 × tiers 0 … 3, then `hero`
  (pp-100, tier 0); 256 × 256, beat 0, no glow.
- **D5 (accepted):** manifest and 20 shader pins through the shared bodies; pins start `RECORD` and are filled from
  the iOS 27.2 run.
- **D6 (accepted, clarify 3):** a 12-checkpoint session on pp-001 through the shared script.
- **D7 (accepted):** `qualityTiers` 4 (committed); `TierChecks.problems` proves a tier change is presentation only.
- **D8 (accepted, clarify 5):** 12 memory cycles, the 16 MB bound only when isolated, 0 `gpuParts` always.
- **D9 (accepted):** 18 new `<class>-tier<t>` parity grids complete the 32 pairs; existing cases unchanged.
- **D10 (accepted):** command settings through `Settings.for_game("PhasePrism", "phase-prism", …)` with parts host,
  sim27, sim26, memory and stills (the package part joins at R03-G08-10).
- **D11 (accepted):** the round-three copy check lifts Q1 and Q2 into VisualCoreTestSupport (pure, test-only), with
  `///` docs, host tests, the API baseline and the documented-API check; adopted by Spires, Locksmith and Bessel
  Fountain; Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix keep their files (research D11).

## Constitution Check

*GATE: passes before Phase 0 research; re-checked after Phase 1 design.*

| Principle | Status |
|---|---|
| I. Proven renderer only | Pass: goldens and grids use the existing GL ES → ANGLE → Metal path. |
| II. App-neutral API, reuse | Pass: shared pieces unchanged; lifts Q1, Q2 (D11) adopted by three games unchanged. |
| II-a. Preserve the reference | Pass: the seven-step reference regression in two chunks (`reference-1`, `-2`). |
| III. Explicit GPU lifecycle | Pass: one `RenderHost` per suite, no leak; `gpuParts` 0 after each warning and close. |
| IV. Host-testable, test-first | Pass: checker and golden set pure and host-tested; tests drafted before the code. |
| V. Implementation before devices | Pass: no device step; SC-008 is a [device] task after `ImplementationLock-100`. |
| VI. Evidence over assertion | Pass: every exit gate is a `run-check` attestation; agent reports are not evidence. |
| VII. Native, accessible UI | Pass: no UI change; the session pins VoiceOver values; audits wait for devices. |
| VIII. Public APIs, privacy | Pass: no network, no new API; R03-G08-08's privacy audit stays in the host part. |
| IX. Bounded untrusted input | Pass: fixtures are strict schema 1 JSON; a malformed one fails by file and key. |
| X. Licensing and provenance | Pass: no asset; goldens are frames of code. |
| XI. One app, stable identity | Pass: no target; `r03-g08.phase-prism` unchanged; app link only at X-R03-G08. |
| XII. One purchase, no ads | Pass: unchanged; the game never asks the store. |
| XIII. Code-driven visuals | Pass: goldens are GL frames of the code renderer; no stored art. |

Post-design re-check: unchanged (pass). No Complexity Tracking entry.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g08-09-unit-integration-simulator-and-shad/
├── spec.md · plan.md · research.md · data-model.md · quickstart.md
├── contracts/regression.md
├── checklists/            (speckit-checklist)
└── tasks.md               (speckit-tasks; not created here)
```

### Source code and ownership (one writer per file)

Paths without a prefix are under `Packages/ExperiencesRound03/PhasePrism/`. The lead is A.

```text
Core/PhasePrismRegression.swift, CoreTests/PhasePrismRegressionTests.swift                 (new, agent B)
Scene/PhasePrismGolden.swift, SceneTests/PhasePrismGoldenTests.swift                       (new, agent C)
ExperienceTests/PhasePrismGoldenFrameTests.swift                                           (new, agent D)
ExperienceTests/PhasePrismLookParityTests.swift              (existing; class × tier grids added, agent E)
ExperienceTests/PhasePrismSessionTests.swift                                               (new, agent F)
ExperienceTests/PhasePrismMemoryTests.swift                                                (new, agent G)
scripts/phase_prism_regression.py + a snippet file of its script test class              (new, agent G)
Packages/VisualCore/Sources/VisualCoreTestSupport/ParityTierPairs.swift (new), GoldenFrameSuite.swift (Q2 added),
  Packages/VisualCore/Tests/VisualCoreTestSupportTests/ParityTierPairsTests.swift (new)           (agent H)
ColorAlchemySpires, GradientLocksmith, BesselFountain ExperienceTests/<Game>LookParityTests.swift and
  <Game>GoldenFrameTests.swift (adopt Q1 and Q2; every expectation text unchanged)                (agent I)
```

Module owners (Principle II): the checker in PhasePrismCore, the golden set in PhasePrismScene, every test body in the
game's test targets on VisualCoreTestSupport / VisualCoreRendering; any lifted piece goes to VisualCoreExperience
(pure), VisualCoreTestSupport (test kits) or VisualCoreRendering (GL kits) as D11 decides.

One wave of eight agents (B … I; H and I first, since D and E build on Q1 and Q2) drafting in scratchpad copies: no
build, no commit, no edit of the repository tree. The lead (A) owns `Packages/ExperiencesRound03/Package.swift`,
`docs/api` (the baseline), `Packages/VisualCore/README.md`, `scripts/test_scripts.py` (agent G hands over a snippet
file), `scripts/experience_regression.py` (unchanged), `.github/workflows/ci.yml` (unchanged: half b's
filter already names `PhasePrism`), the two fixtures (made with the switch), the shader pins' values, the API baseline,
the stills, README, `docs/automatedtesting.md`, the ledger and every build, test and commit. Agents' Swift is installed
by the lead and retested before any task is ticked.

## Boundary APIs

See [contracts/regression.md](contracts/regression.md). Behaviour is as contracted; names are proposals until
implement.

## GL context lifecycle

- One `RenderHost` per suite (golden frames, parity, session, each memory drawing cycle); every replaced drawing and
  the last one hold 0 `gpuParts`; every host is destroyed with no leaked GPU object (the R03-G08-05 lit lifecycle).
- The memory suite makes each drawing on a host of its own only after the previous drawing's cycle, so a memory
  warning never releases one drawing's objects while the other's context is current.
- The golden frames draw `PhasePrismLitDrawing` alone (`drawLit`), never its effect scene, so the shared glow graph
  (tiers 0 … 2) is not in a golden.

## CPU renderer isolation and numeric stability

- Gameplay truth stays CPU and exact: beads, rings and traps are judged in Gaussian integers (`PhasePrismCrystal`);
  the checker and the golden set are pure; shaders only portray.
- The CPU twin `PrismShading` (Double) is compared with the GPU (float) on 64 × 64 cells within 2/255 per 8-bit
  channel; no golden is compared with the twin, so the twin can never mask a GPU change.
- Frame digests are of 8-bit RGBA bytes; runtimes within 2/255 (both stills sets byte-equal today).
- Frames at beat 0, clues off, no highlight and no celebration call (factor 1 by default), so neither the shimmer
  wave, the solved bead pulse nor an interaction state moves a golden.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a `PROBE` line;
a missing runtime is NOT RUN; a refused, undecided or unsolvable re-solve fails as `fewest`; a refused replay or a
commit that is not `solved` fails as `witness`; a write-switch run fails on purpose after writing.

## Compile and test plan

Each command runs under `python3 scripts/migration_ledger.py run-check --gate R03-G08-09 --name <name> -- <command>`.

`PKG` below stands for `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
ExperiencesRound03-Package --action test`; `PP` for `PhasePrismExperienceTests/PhasePrism`.

- `host-build`: `swift build --build-tests --package-path Packages/ExperiencesRound03`.
- `api-before`, `api`: `python3 scripts/check_public_api.py`.
- `vc-host`: `swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests`; `vc-host-all`
  (`swift test --package-path Packages/VisualCore`, as R03-G08-08's `vc-host`) once after T-009.
- `documented-api`: `python3 scripts/check_documented_api.py --sources
  Packages/VisualCore/Sources`.
- `host-regression`: `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrism`.
- `serial-times`: `swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter
  "PhasePrismRegressionTests|PhasePrismGoldenTests"`.
- `sim27-golden`, `sim26-golden`: `PKG --destination sim-27.2` (`sim-26.5`) `--result-name g0809-sim27-golden`
  (`g0809-sim26-golden`) `--only-testing PPGoldenFrameTests PPLookParityTests`.
- `stills-compare`: `python3 scripts/compare_stills.py --dir docs/apps/phase-prism/stills-golden`.
- `adopters-before-sim27`, `adopters-before-sim26`: the same six suites on the tree before the adoption (T-003),
  the baseline of the `PROBE look-parity` lines.
- `adopters-sim27`, `adopters-sim26`: `PKG --destination sim-27.2` (`sim-26.5`) `--only-testing` the LookParity and
  GoldenFrame suites of Color Alchemy Spires, Gradient Locksmith and Bessel Fountain (Q1, Q2 adoption: pins, probe
  lines and stills unchanged).
- `sim27-session`, `sim26-session`: `PKG … --only-testing PPSessionTests`.
- `memory`: `python3 scripts/phase_prism_regression.py --only memory`.
- `script-tests`: `python3 scripts/test_scripts.py`.
- `phase-prism-regression`: `python3 scripts/phase_prism_regression.py`.
- `fountain-regression`, `locksmith-regression`, `spires-regression`, `archipelago-regression`,
  `prism-regression` (Prism Symphony), `ripple-regression`, `helix-regression`: the seven earlier games' commands
  with `--only host`.
- `sim27-all`, `sim26-all`: `PKG … --only-testing PhasePrismCoreTests PhasePrismSceneTests
  PhasePrismExperienceTests` (split by test class with `--only-testing` if a run nears 540 s).
- `ci-local-a`: `swift test --package-path Packages/ExperiencesRound03 --filter
  "BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago"`; `ci-local-b`: the same with
  `--filter "HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism"` (CI's half b filter).
- `reference-1`: `python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`; `reference-2`: `python3 scripts/release_check.py --only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`.
- `adopters-manifest-write-spires`, `-locksmith`, `-fountain` (after the Q1/Q2 adoption, one run-check each):
  `python3 scripts/check_package_manifest.py --experience <id>
  --write` for `r03-g05.color-alchemy-spires`, `r03-g06.gradient-locksmith` and `r03-g07.bessel-fountain` (their
  manifests hash the two edited test files; only those hashes change).
- `<game>-package`: `python3 scripts/check_package_manifest.py --experience <id>` for each of the seven existing
  manifests (full ids `r03-g0N.<game>`: bessel-fountain, color-alchemy-spires, gradient-locksmith,
  harmonic-archipelago, harmonic-helix, prism-symphony, ripple-clockwork).
- `docs`, `docs-steering`: `python3 scripts/validate_docs.py`, `python3 scripts/validate_autocreator.py`.
- `catalog`: `python3 scripts/build_catalog.py --check` (the last closing step before seal and record).

Simulator matrix: sim-27.2 and sim-26.5 in parallel, each `xcodebuild_package.py` call builds once and runs its
chunk; the memory part alone on sim-27.2 (never in a process with a still suite). The gate's interface evidence is the
iOS 27.x run; iOS 26.5 runs the same suites (FR-010). No XcodeGen or app target change (the app links the game at
X-R03-G08). The reference regression runs in its two chunks at the closing checks, as at R03-G07-09.

## Deterministic fixture format

`golden-frames.json` and `session-transcript.json`, schema 1, keys sorted, LF, written only with
`VC_WRITE_GOLDENS=1` (on the simulator `TEST_RUNNER_VC_WRITE_GOLDENS=1`), after which the test fails on purpose;
see [data-model.md](data-model.md). No fixture holds a path, a UUID, a date or a device name.

## Device automation (prepared, disabled)

SC-008 (frame time and memory per tier on D1–D3) is a [device] task. Nothing installs, launches or tests on a device
before `python3 scripts/migration_ledger.py guard-device` passes after `ImplementationLock-100`; Phase Prism's
device rows and package manifest join at R03-G08-10, as Bessel Fountain's did at R03-G07-10.

## Bounded memory budget

16 MB (16 × 1,048,576 bytes) growth over 12 cycles relative to cycle 1, applied only in a process of its own
(`TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1`); 0 live GPU parts of the lit and geometry drawings after each warning
and close, always. Bessel Fountain's last run grew 98,304 bytes over its 12 cycles, far inside the bound.

## Pre-mortem (wave mathematics visual complexity)

Phase Prism draws a steel frame, frosted chambers whose thin-film dial colour encodes the quarter-turn phase (film
share falls with the tier), pointers, coloured sources whose shimmer is a travelling wave (`vc/wave.glsl`, amplitude
falling with the tier, off at tier 3), beads whose glow follows the facet intensity of the summed packets (with a
solved pulse at the rhythm amplitude), gold rings full or dim, trap cages red only when lit, a radial backdrop per
palette (amethyst, citrine, opal, quartz, sapphire), four highlight and seven clue programs, and a glow pass at
tiers 0 … 2.
The eight shared includes (`vc/lighting.glsl`, `surface`, `glass`, `wave`, `code`, `radial`, `fit`, `color`) feed
several games. How it could fail silently: a frame drawn mid-shimmer would move with any timing change; a golden
with the glow would blur a ring's full → dim flip away; a judge change that leaves a bead dark at the target would
show only as a brightness shift; tier 3 frames (no film, no shimmer, no glow) could hide a film-colour regression; a
clue or highlight variant left on would pin glyph pixels instead of the look; an include edit would pass if only the
game's own text were pinned. Answers: frames at beat 0 at the stored target (every bead lit, every ring full and, by
the rules, no trap lit, so a lit → dark, full → dim or dark → red flip changes the digest), clues off, no highlight,
no glow; the 20 expanded-source pins name the shader first, includes and every variant included; the 32 class × tier
parity grids (source and bead at the moving beat 120) show which class and tier moved, and the four tiers of every
band level have their own frames, so a tier-0 film change is never hidden by tier 3.

## Analysis amendments (2026-12-11)

- Verified in code (read-only): the one `GoldenFrameSuite.shaderSources(vertexName:vertex:fragments:expand:)` form
  (no `vertices:` form, no `programs`, no `ParityTierPairs`); `GoldenFrameSuiteTests.swift` in
  `Packages/VisualCore/Tests/VisualCoreTestSupportTests`; `PrismCurriculum` has every `RegressionCurriculum` member;
  `RegressionCheck.replay` (move i at tick i, commit at n); the curriculum data of pp-001, pp-037 and pp-100; 20
  shader sources (2 vertex stages, `fragmentName(program:)` 0 … 17, GLSL ES 3.00 from `ShaderLibrary.versionLine`);
  14 of 32 parity pairs today; the adopters' GoldenFrame line ranges; seven manifests and their ids; every planned
  run-check name unused; R03-G07-09's memory growth 98,304 bytes.
1. Adopters' baseline (H1): T-003 adds `adopters-before-sim27` / `adopters-before-sim26` on the unchanged tree;
   T-013 compares `PROBE look-parity` with them (the sealed R03-G05/G06/G07-09 logs predate later suite and include
   changes) and expects no `PROBE shader-digest` line. Files: tasks.md T-003, T-013; plan compile list.
2. Q2 forwarding (M1): the one-vertex `shaderSources` calls the new form inside `withoutActuallyEscaping(vertex)`.
   Files: tasks.md T-007; contracts/regression.md.
3. New parity grids (M2): a separate `classTierCases`, names unique over all four lists, `pairs` with
   `slot: { $0.partClass?.rawValue }`, `pair` only at the single-tier wanted sets. File: tasks.md T-021.
4. Band probe (M3): the shared `PROBE regression band=<b> levels=20 failures=0`. File: tasks.md T-015.
5. GL suites (M4): `#if os(iOS)` and `@Suite(.serialized) @MainActor` for every new ExperienceTests file. File:
   tasks.md conventions.
6. Layout alteration (M5): a fallback (one packet's `allowed` harmonics widened) when no one-trap removal admits a
   second setting. Files: tasks.md T-015; research D2 (L2 wording).
7. Low: `everyPair` ranges 533-536, 495-498, 510-513 (L1); three manifest-write run-checks (L3); memory palette from
   pp-001's entry and `drawing.look.tier == core.qualityTier` (L4, L6); session `lockedNumber` 2 (L4); replay split
   `dropLast` / `last` (L5, data-model); `vc-host-all` once after T-009 (L7).
- Stale assumptions to verify before execution: a level whose one-trap removal (or fallback) admits a second
  solving setting, and the parts the first run names (T-015, research D2); the observed `undo` checkpoint state
  (T-026, D6); each host test under 10 s with 100 re-solves at 4,000,000 (T-019) and CI half b's duration;
  `api` adds exactly six baseline lines; iOS 27.2 and 26.5 stills byte-equal (T-024); the adopters' before-run
  probe sets equal their after-run sets (T-013).
- Identity: `r03-g08.phase-prism` (digest domain `r03-g08.phase-prism.v2`, 4 tiers); unique mechanic: quarter-turn
  chamber phase dials on a ring of 4 and packet harmonics, judged exactly in Gaussian integers at beads, rings and
  trap cages; shader signature: thin-film dial colour on frosted chambers, travelling-wave source shimmer
  (`vc/wave.glsl`) and facet-intensity bead glow, unchanged here and pinned as 20 expanded sources.
- No blocker remains.
```

## Complexity Tracking

None.
