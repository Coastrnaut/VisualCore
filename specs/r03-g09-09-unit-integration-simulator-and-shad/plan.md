# Implementation Plan: R03-G09-09 — Polar Waveglass: Unit, integration, simulator and shader regression

**Branch**: `r03-g09-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g09-09-unit-integration-simulator-and-shad/spec.md` (both
Clarifications sessions of 2026-12-22).

## Summary

The feature adds the regression that guards Polar Waveglass and adds no rule and no visual. It is written on the
shared regression pieces of R03-G02-09 … R03-G08-09 unchanged (the pieces Phase Prism used at R03-G08-09, the
R03-G08-09 lifts Q1 `ParityGrid` pairs and Q2 `GoldenFrameSuite` shader sources included). The round-three copy check
(research D11) compared Phase Prism's regression files and the seven earlier games' body by body and found two bodies
Polar Waveglass would otherwise copy a fourth and seventh time; both are lifted into VisualCoreTestSupport before the
wave and adopted by the games that wrote them, with every pinned result unchanged byte for byte (FR-012):

- **R1:** `PuzzleSessionTestHosting.moves(fromOutput:)`, the moves of the recorded outputs from an index on (the
  `actions(of:from:)` body of six games' Session suites).
- **R2:** `GoldenDrawingState` and `GoldenFrameSuite.drawingProblems(label:frame:state:)`, the eight golden-drawing
  checks (the identical `drawingProblems` body of three games' GoldenFrame suites).

- **Polar Core:** `PolarRegression.check(catalog:digest:)` and `check(entry:)` (parts witness, budget, fewest,
  moves, unique, target, digest) on the shared `RegressionCheck` and `RegressionCheck.replay`.
- **Polar Scene:** `PolarGolden.frames` (21) on the shared `GoldenFrameSet`.
- **Polar tests:** golden frames, 44 parity class × tier pairs (11 surface part classes × 4 tiers; 33 new grids),
  19 shader pins, a 12-checkpoint session on pw-001, 12 memory cycles, save and kept-solution alterations, tier
  independence, witness replay through the experience core.
- **Script:** `scripts/polar_waveglass_regression.py` (settings only) and its script test class on the shared
  `GameRegressionScriptCase` mixin.

All names below that do not yet exist in the tree are proposals; final names and argument labels are settled at
implement and recorded in research.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency); GLSL ES 3.00 (unchanged, pinned only); Python 3 standard library.

**Primary Dependencies**: `PolarWaveglassCore` already links `VisualCoreExperience` (since R03-G09-07), so no package
edge is added for the checker. `PolarWaveglassSceneTests` and `PolarWaveglassExperienceTests` already depend on
VisualCoreTestSupport and VisualCoreExperience; the Experience test target gains `resources: [.copy("Fixtures")]` if
it has none (checked at implement). No earlier game's target changes.

**Storage**: `PolarWaveglass/ExperienceTests/Fixtures/golden-frames.json` and `session-transcript.json`, schema 1,
written only with `VC_WRITE_GOLDENS=1` (data-model.md).

**Testing**: Swift Testing on the macOS host (`swift test`) and on sim-27.2 / sim-26.5 through
`scripts/xcodebuild_package.py`; stills with `scripts/compare_stills.py`; script tests with `scripts/test_scripts.py`.

**Target Platform**: iOS 26+ (the app), macOS host tests for Core and Scene.

**Project Type**: mobile app (one app; experience R03-G09 in package `Packages/ExperiencesRound03`).

**Performance Goals**: each host test under 10 s, measured serially and locally (never asserted on CI); each
simulator run under 540 s. The 100 re-solves run on the host at the solver's default budget (4,000,000).

**Constraints**: no clock, random source or network; regeneration only with the switch; no rule, level, save or look
change; the earlier games' fixtures, pins and script output byte-identical.

**Scale/Scope**: 100 levels; 21 golden frames; 44 parity pairs; 19 shader pins; 12 checkpoints; 12 memory cycles;
two lifts with up to six adopters.

**Unknowns**: none blocking (spec clarifications 1–5, research D1–D11).

## Architecture (text diagram)

```text
                       Packages/VisualCore                                Packages/VisualCoreRendering
  VisualCoreExperience: RegressionFailure, RegressionCheck(+replay),   VisualCoreRendering: GoldenFrameRender,
                        GoldenFrame, GoldenFrameSet, PuzzleExperience   ParityScene, ParityRun, StillProbe,
                        Core, PuzzleSessionGame                         RenderMemoryCycle, PuzzleMemoryCycles,
  VisualCoreTestSupport: RegressionFixtures, GoldenManifest,            ProcessMemory
                        GoldenFrameSuite (+R2 drawingProblems),
                        GoldenDrawingState (R2), ShaderSourcePins,
                        SessionTranscript, SessionCheckpoint,
                        ParityGrid (+pairs), FootprintCycles, CoreDriver,
                        RegressionExpect, TierChecks, RegressionCurriculum,
                        PuzzleSaveAlteration, PuzzleSessionScript,
                        PuzzleSessionHosting,
                        PuzzleSessionTestHosting (+R1 moves(fromOutput:)),
                        SceneAccessibilitySummary
                                   ▲                                              ▲
  PolarWaveglassCore ── PolarRegression ─► RegressionCheck        (edge exists since R03-G09-07)
  PolarWaveglassScene ─ PolarGolden ─────► GoldenFrameSet         (edge exists)
  PolarWaveglassCoreTests ──── PolarWaveglassRegressionTests ─► RegressionExpect, RegressionCurriculum
  PolarWaveglassSceneTests ─── PolarWaveglassGoldenTests ─► PuzzleSaveAlteration, CoreDriver.witnessRun, TierChecks
  PolarWaveglassExperienceTests ─┬─ GoldenFrameTests ─► GoldenFrameSuite (R2), GoldenManifest, ShaderSourcePins,
                                 │                      GoldenFrameRender (PolarWaveglassLitDrawing, no glow)
                                 ├─ LookParityTests ──► ParityScene, ParityGrid (pairs), WaveglassShading (CPU twin)
                                 ├─ SessionTests ─────► PuzzleSessionScript (R1), SessionTranscript, CoreDriver,
                                 │                      SceneAccessibilitySummary (input view, guide view, drawing)
                                 └─ MemoryTests ──────► PuzzleMemoryCycles, RenderMemoryCycle, FootprintCycles
  scripts/polar_waveglass_regression.py ─► scripts/experience_regression.py (Settings.for_game) ◄─ eight earlier games
```

## Call and data flow

1. **Catalog (host, Core):** `PolarCurriculum.load()` → for each `PolarCurriculumEntry`: `RegressionCheck.replay` of
   `PolarWaveglassReplay.actions(for:)` (ticks 1 … n, commit at n + 1) on a fresh `PolarWaveglassPlay` → outcome
   `solved`, moves == `moveCount`, setting == `target`; then `PolarWaveglassSolver.solve(level, …)` at
   `defaultBudget` → the witness compared with the stored moves, `moveCount`, `changedVariables`, `solutionCount` 1
   and target; the digest against the pin `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b` →
   sorted `[RegressionFailure]`.
2. **Core witness (host, Scene):** `PolarWaveglassExperienceCore.prepare(seed: 0)` driven by `CoreDriver.witnessRun`:
   `level.open`, then per stored move `polar.<dial> [lens, direction]`, then `play.commit` → solved with the moves
   spent exact; `TierChecks.problems` over tiers 0 … 3.
3. **Golden frames (simulator, Experience):** `PolarGolden.frames` → per frame `PolarWaveglassLitStillTests.entry`
   and `drawing(entry, setting: entry.target, tier:)` → beat 0, clues off → `GoldenFrameSuite.drawingProblems` (R2)
   → `GoldenFrameRender.run` (256 × 256 RGBA) → SHA-256 → `GoldenManifest.checkOrWrite` against
   `Fixtures/golden-frames.json`; with `VC_WRITE_STILLS` the PNGs land in
   `docs/apps/polar-waveglass/stills-golden/ios27|ios26`.
4. **Shader pins (simulator):** `PolarWaveglassShaders.expanded(_:named:)` of the 2 vertex stages and the 17 fragment
   programs → SHA-256 → `ShaderSourcePins.check`.
5. **Session (simulator):** input view events → interaction outputs → `moves(fromOutput:)` (R1) → `ExperienceAction`s
   on the core → drawing and guide panel updated → `SessionCheckpoint` (core digest, 128 × 128 frame digest,
   `SceneAccessibilitySummary` value) → `SessionTranscript.checkOrWrite` against `Fixtures/session-transcript.json`.
6. **Memory (simulator, own process):** 12 × (prepare, lit drawing cycle, geometry drawing cycle) →
   `FootprintCycles.recordMessages` with the bound applied only under `POLAR_WAVEGLASS_MEMORY_ISOLATED=1`.
7. **Command:** `polar_waveglass_regression.py` → shared `experience_regression.main` → one summary line per part.

## Decisions (ADR style; detail in research.md)

- **D1 (accepted):** parity bound 2/255 per channel (the R03-G09-05 bound).
- **D2 (accepted):** five catalog alteration kinds on in-memory copies (host, Core); save byte and kept solution
  through the R03-G09-08 checked restore (host, Scene); golden frame and shader source on the simulator.
- **D3 (accepted):** witness replay on the shared `RegressionCheck.replay`; a fresh play has no tick, so tick 1 is the
  first accepted.
- **D4 (accepted, clarify 1):** golden set pw-001, pw-021, pw-041, pw-061, pw-081 × tiers 0 … 3, then `hero` (pw-100,
  tier 0); 256 × 256, beat 0, no glow.
- **D5 (accepted):** manifest and 19 shader pins through the shared bodies; pins start `RECORD` and are filled from the
  iOS 27.2 run.
- **D6 (accepted, clarify 3):** a 12-checkpoint session on pw-001 through the shared script, the accessibility value
  through the shared `SceneAccessibilitySummary`.
- **D7 (accepted):** `qualityTiers` 4 (committed); `TierChecks.problems` proves a tier change is presentation only.
- **D8 (accepted, clarify 5):** 12 memory cycles, the 16 MB bound only when isolated, 0 `gpuParts` always.
- **D9 (accepted):** 33 new `<class>-tier<t>` parity grids complete the 44 pairs; existing cases unchanged.
- **D10 (accepted):** command settings through `Settings.for_game("PolarWaveglass", "polar-waveglass", …)` with parts
  host, sim27, sim26, memory and stills (the package part joins at R03-G09-10).
- **D11 (accepted):** the copy check lifts R1 and R2 into VisualCoreTestSupport (pure, test-only), with `///` docs, host
  tests, the API baseline and the documented-API check; R1 adopted by Phase Prism, Bessel Fountain, Gradient Locksmith,
  Color Alchemy Spires, Harmonic Archipelago and Prism Symphony; R2 by Phase Prism, Bessel Fountain and Gradient
  Locksmith and by Color Alchemy Spires (no celebration check: `celebrationFactor` nil); Harmonic Archipelago keeps its
  `drawingProblems` (its "interference" text is not R2's); Ripple Clockwork and Harmonic Helix keep their files.

## Constitution Check

*GATE: passes before Phase 0 research; re-checked after Phase 1 design.*

| Principle | Status |
|---|---|
| I. Proven renderer only | Pass: goldens and grids use the existing GL ES → ANGLE → Metal path. |
| II. App-neutral API, reuse | Pass: shared pieces unchanged; lifts R1, R2 (D11) adopted with results unchanged. |
| II-a. Preserve the reference | Pass: the seven-step reference regression in two chunks (`reference-1`, `-2`). |
| III. Explicit GPU lifecycle | Pass: one `RenderHost` per suite, no leak; `gpuParts` 0 after each warning and close. |
| IV. Host-testable, test-first | Pass: checker and golden set pure and host-tested; tests drafted before the code. |
| V. Implementation before devices | Pass: no device step; SC-008 is a [device] task after `ImplementationLock-100`. |
| VI. Evidence over assertion | Pass: every exit gate is a `run-check` attestation; agent reports are not evidence. |
| VII. Native, accessible UI | Pass: no UI change; the session pins VoiceOver values; audits wait for devices. |
| VIII. Public APIs, privacy | Pass: no network, no new app API; R03-G09-08's privacy audit stays in the host part. |
| IX. Bounded untrusted input | Pass: fixtures are strict schema 1 JSON; a malformed one fails by file and key. |
| X. Licensing and provenance | Pass: no asset; goldens are frames of code. |
| XI. One app, stable identity | Pass: no target; `r03-g09.polar-waveglass` unchanged; app link only at X-R03-G09. |
| XII. One purchase, no ads | Pass: unchanged; the game never asks the store. |
| XIII. Code-driven visuals | Pass: goldens are GL frames of the code renderer; no stored art. |

Post-design re-check: unchanged (pass). No Complexity Tracking entry.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g09-09-unit-integration-simulator-and-shad/
├── spec.md · plan.md · research.md · data-model.md · quickstart.md
├── contracts/regression.md
├── checklists/            (speckit-checklist)
└── tasks.md               (speckit-tasks; not created here)
```

### Source code and ownership (one writer per file)

Paths without a prefix are under `Packages/ExperiencesRound03/PolarWaveglass/`. The lead is A.

```text
Core/PolarWaveglassRegression.swift, CoreTests/PolarWaveglassRegressionTests.swift             (new, agent B)
Scene/PolarWaveglassGolden.swift, SceneTests/PolarWaveglassGoldenTests.swift                   (new, agent C)
ExperienceTests/PolarWaveglassGoldenFrameTests.swift                                           (new, agent D)
ExperienceTests/PolarWaveglassLookParityTests.swift          (existing; class × tier grids added, agent E)
ExperienceTests/PolarWaveglassSessionTests.swift                                               (new, agent F)
ExperienceTests/PolarWaveglassMemoryTests.swift                                                (new, agent G)
scripts/polar_waveglass_regression.py + a snippet file of its script test class              (new, agent G)
Packages/VisualCore/Sources/VisualCoreTestSupport/PuzzleSessionTestHost.swift (R1 added),
  GoldenDrawingChecks.swift (new, R2), and their tests in
  Packages/VisualCore/Tests/VisualCoreTestSupportTests/                                          (agent H)
PhasePrism, BesselFountain, GradientLocksmith, ColorAlchemySpires, HarmonicArchipelago, PrismSymphony
  ExperienceTests/<Game>SessionTests.swift (R1) and, where D11 says, <Game>GoldenFrameTests.swift (R2)
  (every expectation text unchanged)                                                             (agent I)
```

Module owners (Principle II): the checker in PolarWaveglassCore, the golden set in PolarWaveglassScene, every test
body in the game's test targets on VisualCoreTestSupport / VisualCoreRendering; the lifts in VisualCoreTestSupport.

One wave of eight agents (B … I; H and I first, since D and F build on R2 and R1) drafting in scratchpad copies: no
build, no commit, no edit of the repository tree. The lead (A) owns `Packages/ExperiencesRound03/Package.swift`,
`docs/api` (the baseline), `Packages/VisualCore/README.md`, `scripts/test_scripts.py` (agent G hands over a snippet
file), `scripts/experience_regression.py` (unchanged), `.github/workflows/ci.yml` (unchanged: group c's filter already
names `PolarWaveglass`), the two fixtures (made with the switch), the shader pins' values, the stills, the adopters'
package manifests, README, `docs/automatedtesting.md`, the ledger and every build, test and commit. Agents' Swift is
installed by the lead and retested before any task is ticked.

## Boundary APIs

See [contracts/regression.md](contracts/regression.md). Behaviour is as contracted; names are proposals until
implement.

## GL context lifecycle

- One `RenderHost` per suite (golden frames, parity, session, each memory drawing cycle); every replaced drawing and
  the last one hold 0 `gpuParts`; every host is destroyed with no leaked GPU object (the R03-G09-05 lit lifecycle).
- The memory suite makes each drawing on a host of its own only after the previous drawing's cycle, so a memory
  warning never releases one drawing's objects while the other's context is current.
- The golden frames draw `PolarWaveglassLitDrawing` alone, never its effect scene, so the shared glow graph (tiers
  0 … 2) is not in a golden.

## CPU renderer isolation and numeric stability

- Gameplay truth stays CPU and exact: gates and shards are judged on the integer crest grid of R03-G09-01; the
  checker and the golden set are pure; shaders only portray.
- The CPU twin `WaveglassShading` (Double) is compared with the GPU (float) on 64 × 64 cells within 2/255 per 8-bit
  channel; no golden is compared with the twin, so the twin can never mask a GPU change.
- Frame digests are of 8-bit RGBA bytes; runtimes within 2/255 (every Polar stills set byte-equal today).
- Frames at beat 0, clues off, no highlight and no celebration call, so neither the rim shimmer, the solved pulse nor
  an interaction state moves a golden.

## Fail-closed paths

A missing, malformed or wrong-schema fixture fails by file and key; a `RECORD` shader pin fails with a `PROBE` line;
a missing runtime is NOT RUN; a refused, undecided or unsolvable re-solve fails as `fewest`; a refused replay or a
commit that is not `solved` fails as `witness`; a write-switch run fails on purpose after writing; an R2 drawing state
with any deviation gives a named problem text.

## Compile and test plan

Each command runs under `python3 scripts/migration_ledger.py run-check --gate R03-G09-09 --name <name> -- <command>`.

`PKG` below stands for `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
ExperiencesRound03-Package --action test`; `PW` for `PolarWaveglassExperienceTests/PolarWaveglass`.

- `host-build`: `swift build --build-tests --package-path Packages/ExperiencesRound03`.
- `api-before`, `api`: `python3 scripts/check_public_api.py` (`--update` once for R1, R2).
- `vc-host`: `swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests`; `vc-host-all`
  (`swift test --package-path Packages/VisualCore`) once at the closing checks.
- `documented-api`: `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources`.
- `adopters-before-sim27`, `adopters-before-sim26`: the adopters' Session and GoldenFrame suites on the tree before
  the adoption, the baseline of the transcripts and `PROBE` lines.
- `adopters-sim27`, `adopters-sim26`: the same suites after adopting R1 and R2 (pins, transcripts, probe lines and
  stills unchanged).
- The adopters' host suites: covered by the eight `<game>-regression --only host` commands and `ci-local-a/b/c`
  (analyze amendment U1; no separate `adopters-host` run).
- `adopters-manifest-write-<game>` then `<game>-package`: `python3 scripts/check_package_manifest.py --experience
  <id> [--write]` for each adopter with an edited test file (only those files' hashes change).
- `host-regression`: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglass`.
- `serial-times`: `swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter
  "PolarWaveglassRegressionTests|PolarWaveglassGoldenTests"`.
- `sim27-golden`, `sim26-golden`: `PKG --destination sim-27.2` (`sim-26.5`) `--result-name g0909-sim27-golden`
  (`g0909-sim26-golden`) `--only-testing PWGoldenFrameTests PWLookParityTests`.
- `stills-compare`: `python3 scripts/compare_stills.py --dir docs/apps/polar-waveglass/stills-golden`.
- `sim27-session`, `sim26-session`: `PKG … --result-name g0909-sim27-session … --only-testing PWSessionTests`.
- `memory`: `python3 scripts/polar_waveglass_regression.py --only memory`.
- `script-tests`: `python3 scripts/test_scripts.py` (alone).
- `polar-regression`: `python3 scripts/polar_waveglass_regression.py`.
- `<game>-regression` for the eight earlier games' commands with `--only host`.
- `sim27-all`, `sim26-all`: `PKG … --only-testing PolarWaveglassCoreTests PolarWaveglassSceneTests
  PolarWaveglassExperienceTests` (split by test class if a run nears 540 s).
- `ci-local-a`, `ci-local-b`, `ci-local-c`: the three round-three host groups (a: `BesselFountain|GradientLocksmith|
  ColorAlchemySpires|HarmonicArchipelago`; b: `HarmonicHelix|PrismSymphony|RippleClockwork`; c:
  `PhasePrism|PolarWaveglass`).
- `reference-1`: `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim
  reference-clean`; `reference-2`: `python3 scripts/release_check.py --only reference-test-anglerendering-ios27
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`.
- `docs`, `autocreator`: `python3 scripts/validate_docs.py`, `python3 scripts/validate_autocreator.py`.
- `catalog`: `python3 scripts/build_catalog.py --check` (the last closing step before seal and record).

Simulator matrix: sim-27.2 and sim-26.5, each `xcodebuild_package.py` call builds once and runs its chunk; result
bundles named `g0909-…` (a name used by an earlier gate stops xcodebuild with exit 64); the memory part alone on
sim-27.2 (never in a process with a still suite). No XcodeGen or app target change (the app links the game at
X-R03-G09). The reference regression runs in its two chunks at the closing checks.

## Deterministic fixture format

`golden-frames.json` and `session-transcript.json`, schema 1, keys sorted, LF, written only with
`VC_WRITE_GOLDENS=1` (on the simulator `TEST_RUNNER_VC_WRITE_GOLDENS=1`), after which the test fails on purpose;
see [data-model.md](data-model.md). No fixture holds a path, a UUID, a date or a device name.

## Device automation (prepared, disabled)

SC-008 (frame time and memory per tier on D1–D3) is a [device] task. Nothing installs, launches or tests on a device
before `python3 scripts/migration_ledger.py guard-device` passes after `ImplementationLock-100`; Polar Waveglass's
device rows and package manifest join at R03-G09-10, as Phase Prism's did at R03-G08-10.

## Bounded memory budget

16 MB (16 × 1,048,576 bytes) growth over 12 cycles relative to cycle 1, applied only in a process of its own
(`TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1`); 0 live GPU parts of the lit and geometry drawings after each
warning and close, always. Phase Prism's R03-G08-10 record grew 131,072 bytes over its 12 cycles, far inside the bound.

## Pre-mortem (wave mathematics visual complexity)

Polar Waveglass draws a steel frame, a frosted disk whose thin film follows ρ(θ) (the sum of the lenses' angular
harmonics), lens glass and twist pointers, a rim whose glow and shimmer follow ρ and the solved gain, crest beads held
(gold), misplaced (amber) or stray (warning red), holding gates, frosted and crossed shards, a radial backdrop per
palette (moonglass, tidepool, nacre, aurora, ember), four highlight and six clue programs, and a glow pass at tiers
0 … 2. Ten shared includes (`vc/code`, `color`, `fit`, `glass`, `highlight`, `lighting`, `radial`, `saturate`,
`surface`, `wave`) feed several games. How it could fail silently: a frame drawn mid-shimmer would move with any
timing change; a golden with the glow would blur a held → stray flip away; a judge change that leaves a gate open at
the target would show only as a colour shift on a small bead; tier 3 frames (no film, no shimmer, no glow) could hide
a film regression; a clue or highlight variant left on would pin glyph pixels instead of the look; an include edit
would pass if only the game's own text were pinned; the petal geometry of a high-petal lens (pw-100 lens 1 has 6
petals) could alias differently on another runtime. Answers: frames at beat 0 at the stored target (every crest held,
no shard crossed, so a held → misplaced or stray, or frost → crossed flip changes the digest), clues off, no
highlight, no glow, checked by R2's eight named problems; the 19 expanded-source pins name the shader first, includes
and every variant included; the 44 class × tier parity grids (rim and beads at the moving beat 120) show which class
and tier moved; every band level has its own four tier frames; the stills of both runtimes are compared within 2/255.

## Amendments (analyze, 2026-12-22)

The analyze step (read-only report checked against the committed source) found five issues; the lead resolved them
in the artifacts:

1. **I1 (HIGH):** R2's `celebrationFactor` is `Double?` (nil: not checked) in data-model.md and the contract, as
   tasks T-006, T-007 and T-013 need for Color Alchemy Spires.
2. **I2 (HIGH):** the R2 adopters are settled: Phase Prism, Bessel Fountain, Gradient Locksmith and Color Alchemy
   Spires (nil celebration); Harmonic Archipelago keeps its `drawingProblems` (second text "interference <reason>")
   and adopts R1 only (spec FR-012, research D11, contract, D11 above).
3. **I3 (MEDIUM):** R2 lives in a new `GoldenDrawingChecks.swift` (spec §Proposed files, contract, ownership above).
4. **I4 (MEDIUM):** `PolarWaveglassCore` has linked VisualCoreExperience since R03-G09-07 (Package.swift comment
   "R03-G09-07: the shared tutorial text"), not R03-G09-08 (spec, plan, research).
5. **U1 (MEDIUM):** the `adopters-host` run is dropped; the adopters' host suites run in T-036 (the eight
   `--only host` commands) and T-038 (`ci-local-a/b/c`).

Stale assumptions to confirm on first run (recorded in the tick texts): the `undo` checkpoint state (twist 3, one move
spent; T-028/T-029); pw-002 locked from fresh progress (T-028); the parts the level-layout alteration names (T-018);
that Spires' seven `drawingProblems` texts equal R2's byte for byte (T-013).

Verified unchanged: the 17 fragment names and order (`PolarWaveglassShaders.fragmentName(program:)`), program 6 and
`backdropFragment`; the parity data (`rhos` 0, 0.5, 1; `rimBeats` 0, 120; five palettes); `pinnedDigest`; the
shared `RegressionExpect.band`, `digestAlterationProblems`, `GoldenManifest.alterationProblems`,
`GoldenFrameSuite.wanted`, `PuzzleSessionScript.staleAndLocked` and `saveRestoreWatch`, `CoreDriver.witnessRun`,
`TierChecks`, `PuzzleSaveAlteration`; the `PuzzleSessionTestHosting` requirements `recordedOutputs` and `moves(of:)`;
the six adopters' line ranges; the test targets' VisualCoreTestSupport and VisualCoreExperience edges. Game identity:
the polar twist dials over a radial film and the 19 expanded shader pins (rim, disk, lenses, gates, shards) are
Polar Waveglass's own; no constitution conflict.

## Complexity Tracking

None.
