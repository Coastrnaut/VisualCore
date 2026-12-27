# Implementation Plan: R03-G21-05 — GLSL lighting and post-processing visual signature of Phase Garden

**Branch**: `main` | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md) | **Gate**: `R03-G21-05`

**Input**: the clarified specification, the independent model `g2105`, the scene of R03-G21-04 and the sibling plans.
Implemented on 2026-12-27; the plan is kept as written. (M) marks a model prediction, (S) a committed source
or record. A figure only a build can give is written "after row <name>".

## Summary

Phase Garden gets its look: glass flowers whose petals are their own ghost trail, bead trails that fade but never
vanish, a rosette of tick rings on the bed, a step that fills the ring before it opens and plays backward through the
same frames, and one light that only the winning bloom gives.

- **`PhaseGardenScene`** (pure, host-tested): look and table, part codes with present and states, the CPU twin.
- **`PhaseGardenExperience`** (iOS): nine part programs and the backdrop, the lit drawing with step, glow and flat
  fallback.
- **Shared code**: no VisualCore change is expected; row 21 proves it. `GhostTrail` is adopted, never copied
  (§GhostTrail branches). One helper has two callers: ruling R2.
- **Model**: 17 pins reproduced, 118 spec figures compared, 0 differ, 74 of 74 checks; three findings beyond the
  spec's figures (R3, R4, R7).
- **Evidence**: 39 run-checks; interface evidence on iOS 27.2 only, through `<export>`; iOS 26.5 belongs to X-R03-G21.

## Technical Context

- **Language/Version**: Swift 6 strict concurrency; GLSL ES 3.00 through the shared expansion.
- **Primary dependencies**: VisualCoreScenes, Math and Simulation (present). `PhaseGardenScene` gains
  VisualCoreShaderSource, EffectsGraph, Parameters and Diagnostics, and `PhaseGardenSceneTests` the same four and
  VisualCoreTestSupport; `PhaseGardenExperience` and its tests the same four and VisualCoreEffects (iOS only). The
  experience tests already have VisualCoreTestSupport.
- **Storage**: none at run time; five PNGs and `SHA256SUMS` as evidence.
- **Testing**: Swift Testing on macOS for the pure targets; `xcodebuild_package.py` on the iOS 27.2 simulator.
- **Target platform**: iOS and iPadOS, deployment target 26.0 (constitution; `Package.swift`); macOS host for the pure
  targets.
- **Project type**: one experience inside the single app. No app target, bundle identifier, scheme or `project.yml`
  link.
- **Performance goals**: the governor's budget is 1/60 s; device cost is measured on devices only.
- **Constraints**: at most 32 uniform vectors per program (18 used, M); a frame of a step changes uniforms only; every
  simulator run under 540 s; new host tests about 30 s of test time (measured 29.8 and 30.1 s); no test asserts
  wall-clock time; mesh digests
  are compared in debug builds only.
- **Scale/Scope**: 4 tiers, 5 palettes, 23 surface cases and the backdrop, 100 levels, at most 484 beads and 22 draws.

## Constitution Check

*Gate: passes before research; re-checked after design.*

| Principle | Before | After design |
|---|---|---|
| I Proven renderer only | pass: `LitPartDrawing` and `EffectScene` on GL ES → ANGLE → Metal | pass: no own blend, cull or depth state (row 19) |
| II App-neutral public API | pass: game types stay in the game's targets | pass: no shared declaration added |
| II-a Preserve the reference | pass: no shared source changes | pass: no regression run is due unless R2 is ruled as a lift |
| III GPU lifecycle and threads | pass: main actor, shared lifecycle | pass: loss, resize and memory warning tested with 0 leaks |
| IV Host-testable, test-first | pass: look, codes, states and twin are pure | pass: 23 named look tests; digest pinned after two agreeing runs |
| V Implementation before devices | pass: simulator only | pass |
| VI Evidence over assertion | pass: figures are tagged | pass: rows whose exit code proves nothing are named |
| VII Native, accessible UI | pass: Reduce Motion, Reduce Flashing, no state by colour alone | pass: R8 names one weak cue; audits wait for devices |
| VIII Public Apple APIs, privacy | pass: no network, tracking or private API | pass |
| IX Bounded untrusted input | pass: look, variety and codes are checked before any GL call | pass: constant array bounds, indices clamped |
| X Licensing and provenance | pass: own code over shared code, no asset | pass |
| XI One app | pass: existing targets of experience R03-G21 | pass |
| XII One purchase, no advertising | pass: no store or advertising code | pass |
| XIII Code-driven visuals and reuse | pass: every shared piece of the spec is used | pass: rows 15 … 20; R2 and R5 name the candidates |

## Project Structure

### Documentation (this feature)

```text
specs/r03-g21-05-glsl-lighting-and-post-processing-v/
├── spec.md, checklists/requirements.md, checklists/look.md   (exist)
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/look.md, contracts/motion.md, contracts/shaders.md
├── contracts/held-share.md                       (only with a lift window)
└── tasks.md                                      (tasks step)
```

### Source files, one writer each

`PG` = `Packages/ExperiencesRound03/PhaseGarden`.

| File | State | Writer |
|---|---|---|
| `PG/Scene/PhaseGardenLook.swift` | new | A |
| `PG/Scene/BloomPartCodes.swift` | new | A |
| `PG/Scene/BloomShading.swift` | new | A |
| `PG/SceneTests/PhaseGardenLookTests.swift` (with `PhaseGardenLookPinTests`) | new | B |
| `PG/SceneTests/PhaseGardenLookProbeTests.swift` | new | lead |
| `PG/Experience/PhaseGardenShaders.swift` | new | C |
| `PG/Experience/PhaseGardenLitDrawing.swift` | new | C |
| `PG/ExperienceTests/PhaseGardenLookParityTests.swift` | new | D |
| `PG/ExperienceTests/PhaseGardenLitSafetyTests.swift` | new | D |
| `PG/ExperienceTests/PhaseGardenLitStillTests.swift` | new | D |
| `Packages/ExperiencesRound03/Package.swift` (two steps) | edited | lead |
| `docs/apps/phase-garden/stills-lit/ios27/` (5 PNGs, `SHA256SUMS`) | new | lead |
| `README.md`, `docs/automatedtesting.md`, spec amendments; `.github/workflows/ci.yml` only if row 32 demands it | edited | lead |

Not edited: `PG/Core`, the three files of `PG/Scene` from R03-G21-04, `PhaseGardenGeometryDrawing.swift`, every
`GLSL/vc/*.glsl`, everything in VisualCore and VisualCoreRendering.

## Component ownership (constitution II)

Every shared piece is used as it is; only the held share may be added, by the lift window below. What stays in the game
has one caller today.

| Component | Owning module | Package |
|---|---|---|
| `Vec3`, `Mat4`, `OrbitCamera`, `LookEncoding`, `LookConstant`, `FieldRangeCheck` | VisualCoreMath | VisualCore |
| `Palette`, `RadialGradient`, `TravellingWave`, `TickBlend` (and the held share, if lifted) | VisualCoreParameters | VisualCore |
| `LitLight`, `LitShading`, `GlassShading`, `SurfaceShading`, `GhostTrail`, `UniformArrayPadding`, `GLSLLiteral` | VisualCoreShaderSource | VisualCore |
| `Mesh`, `VertexCode`, `SphereFraming`, `SpokeLayout`, `ProjectedCoverage` | VisualCoreScenes | VisualCore |
| `GlowSetting`, `EffectGraphDescription`, `EffectGraphValidator` | VisualCoreEffectsGraph | VisualCore |
| `FrameTimeGovernor` | VisualCoreDiagnostics | VisualCore |
| `FlashCounter` | VisualCoreTestSupport | VisualCore |
| `GLSL/vc/*.glsl`, `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `RadialBackdropFrame`, `CodedPartCache`, `LitDrawingLifecycle`, `LitPartRenderScene`, `RenderHost`, `StillProbe`, `ParityRun` | VisualCoreRendering | VisualCoreRendering |
| `EffectScene`, `GlowLitScene` | VisualCoreEffects | VisualCoreRendering |
| look, tables, codes, states and twin of the bloom | none: `PhaseGardenScene` | ExperiencesRound03 |
| programs and lit drawing | none: `PhaseGardenExperience` | ExperiencesRound03 |
| depth-tested class footprint (test code) | none: a lift candidate for VisualCoreScenes (checklist ruling 2) | ExperiencesRound03 |

## Architecture and data flow

```text
PhaseGardenCurriculumEntry ── palette, variety ─────────────┐
frame index ── beat ────────────────────────────────┐       │
step a → b, frame i, N ── TickBlend ── BloomPresent (a, p)  │
                                            │       │       │
gusts, tick ── BloomSceneCache ── BloomSceneSnapshot(s) a, b (parts, trails, flowers, verdict, bounds)
                                   │        │       │       │
                    BloomPartCodes │        ▼       ▼       ▼
           (coded copies, split,   │   BloomStateUniforms, BloomLook (tier ← FrameTimeGovernor)
            petal order ← eye)     ▼        │
                          CodedPartCache    ├──────► BloomShading (CPU twin; host tests, parity)
                                   │        ▼
                                   └─► PhaseGardenLitDrawing (iOS, main actor)
                                        LitPartDrawing: backdrop → ground → loop → pollen → plant → corolla
                                        → trail → cursor → verdict → petals (translucent, far to near)
                                               │ linear light, fit, sRGB, petals premultiplied
                                               ▼
                                        EffectScene.glowWrapped (threshold, blur, add; flash limit)
                                               │ failure at any GL step
                                               └─► PhaseGardenGeometryDrawing (flat, R03-G21-04)
```

**Call flow of one frame.** `setBeat`, `setStep` and `update` store inputs and make no GL call. A tick or gust change
asks the cache for the snapshots, codes the parts whose mesh changed and splits the flowers. `render` goes through the
shared lifecycle to `drawLit`: camera and backdrop once, states once, then one uniform write and one draw per part. The
head and petal orders belong to the hand-over of the part list, at a new snapshot or camera and before the lifecycle's
sync; a petal part is rebuilt only when its permutation changed.

**End of a step.** Frames 0 and N draw the resting snapshot itself through `TickBlend.restingTick`.

## Package dependency graph

```text
VisualCoreMath ◄── VisualCoreParameters (TickBlend) ◄─────┐
VisualCoreScenes, ShaderSource (GhostTrail, levelled),    ├── PhaseGardenScene ──► PhaseGardenCore
EffectsGraph, Diagnostics, Simulation ◄───────────────────┘          ▲
VisualCoreRendering, VisualCoreEffects (iOS) ◄────────────── PhaseGardenExperience
```

No edge from a Core to a Scene, from a Scene to Rendering, or between games. **XcodeGen**: none; the app target does
not link the game before its X gate.

## Decisions (ADR table)

| # | Decision | Rejected | Research |
|---|---|---|---|
| 1 | Present through the shared `TickBlend`; G and O on top | elapsed time; a blend with a direction | D1 |
| 2 | `GhostTrail` adopted, installs wait for it | a second band rule | D2 |
| 3 | Pointer shifted by its turned centre | turning the sphere (0.1000 off, M) | D4, R3 |
| 4 | Petals translucent, sorted heads and petal blocks | one part per petal; no order | D5 |
| 5 | Nine part programs, at most 18 vectors | one program with every list | D6 |
| 6 | All palettes, then all backdrops in the encoding | interleaved | D7 |
| 7 | Order at 512 px; glow band at 1,024 px; stills at 256 px | a stronger present bead | D8, R4 |
| 8 | Corolla part listed for the whole step, outside the clip volume at o = 0 | adding a part inside a step | contracts/motion.md |
| 9 | Scale a compiled height, never compile one | a mesh per frame | D4 |

## Swift ↔ GLSL boundary and fail-closed paths

Swift owns every number. Constants are interpolated from `BloomShading`; state arrives as the uniforms of
[contracts/shaders.md](contracts/shaders.md); vertices carry position, normal and the uv.x code. No uniform buffer, no
texture beyond the shared glow's.

| Failure | Path |
|---|---|
| look or variety out of range | throws `r3-g21.look`, first field named, before any GL call; the drawing keeps its last look |
| unknown palette name, no entry, bad entry | nightbloom, neutral variety |
| tick, gusts or tier refused by the cache | `sceneReason`; previous picture kept |
| codes of a part do not add up | that part whole, opaque, uncoded, dark and still; every failing part is listed in `codeReason` |
| ticks not adjacent, two snapshots that differ in level, gusts, tier or detail row, bad frame, N = 0, Reduce Motion | cut to the tick the step was asked to end on |
| unknown program class, build failure, GL throw | flat fallback, `fallbackReason` |
| glow graph over the effect quota | the shared renderer passes the scene through and records the error; `quotaHoldsOnEveryTier` tests the arithmetic, and the pass-through with a graph made heavier until the validator refuses it at 2,048 px |

Refusals that cannot fire are listed in contracts/look.md with their tests.

## Context lifecycle

`setup` on a new context clears an old fallback; programs and renderers are built on the first frame; `resize`
rebuilds the glow targets; a context loss drops the handles and rebuilds from the coded copies, which are CPU data; a
memory warning calls `releaseGPU()`; `teardown` leaves 0 objects. All through `LitDrawingLifecycle`.

## CPU and renderer isolation

`PhaseGardenScene` imports no rendering module; its types are `Sendable` values without a clock. The drawing is
`@MainActor`, owns its cache and never writes to a play. Uniform values come from pure functions that host tests call.

## Numeric stability

- Resting frames are chosen by an integer frame, never by comparing a floating τ. p is exactly 0 at rest.
- G and O are clamped; at p = 1 the state equals the upper tick with difference 0 (M).
- Bead vertices reach 0.4000 of a tick from their centre, so the band rule keeps 0.1 of a tick on each side.
- The rosette is 0 inside radius 2.20, so its angle is never taken at the centre; `pow` sees a base clamped to 0 … 1.
- Height scales divide by the compiled 0.12, 0.10 or 0.04, never by a share.
- Zero normals pass the shared guard. The least palette luminance is 0.418, so levelling divides safely.
- Petal order compares squared distances; ties go by index.

## Memory budget

Coded copies at most 989,024 bytes on row 0 at the rules bound (M); a petal part's reordered index list at most 7,488
bytes (12 petals of 52 triangles); uniforms below 1 KB per draw; frame, depth and glow targets about 57 MB at 1,290 ×
2,796 px (arithmetic of R03-G19-05, S). Released on a memory warning. Each changed petal order retires one renderer, and
the shared drawing holds at most 16 retired ones: the frame after that rebuilds every part once. A resting camera never
does; the cost under a turning camera is measured at R03-G21-06.

**The 1,024-px measuring draws of R4** exist in one test, `glowBandAndDarkBackdrop` (row 25): 5 scenes at tiers 0 and 3,
before and after the glow, 20 frames. A frame's targets take at most about 28 MiB (E: three colour and three depth
targets at 4 bytes a pixel, two half-size blur targets at 8), far below the 256 MiB effect quota; the two pictures of a
pair take 8 MiB. The CPU side builds coverage masks only (1 byte a pixel, 1 MiB each): a per-pixel sample record as in
`TimeglassFootprint` (96 bytes) would take 96 MiB at this size and stays at 512 px. One host lives at a time and is
destroyed before the next. With these 20 frames the test draws 4 times the pixels of 20 frames at
512 px; R03-G19-05's whole stills run, with both sizes on five levels, took 62.3 s, so row 25's estimate stands (E).

## GhostTrail branches

| | A: `GhostTrail` is in HEAD | B: it is not |
|---|---|---|
| Test | row 4 exits 0 and lists one Swift and one GLSL declaration | row 4 exits 1 and prints nothing |
| Rows that can run | 1 … 39 in order | 1, 2, 3 and 5 pass; 4 is recorded as a failed attempt; 6 … 39 wait |
| Drafting | from HEAD | wave 1 in scratch copies only, from R03-G20-05's committed `ghost-trail.md` |
| Installs | as planned | wave 2 and later wait for the lift commit |
| Afterwards | — | row 4 passes as `ghost-present-r2`, row 1 is repeated on the same `<base>`; the drafts are compared with the committed signatures |

**Rule for the tasks.** No task that runs before the lift commit installs, builds, tests or commits a file that names
`GhostTrail` or `vc_ghost`. The one task that repeats row 4 stands between those tasks and wave 2. A scratch draft
compiles only beside a scratch copy of the drafted lift, which this gate never commits. Its contract is
committed (`db2b96377`) and both patterns of row 4 match it; the signatures stay a proposal until row 4 passes.

Never a second copy, in neither branch. The band rule takes an already computed scalar: Phase Garden passes the plan
radius √(x² + z²), origin 2.40 and pitch 0.40. If the committed lift fixes an axis instead, that contract is corrected
there in one commit.

State at `5eda4c654`, unchanged at `49ddc6a04`: branch B. `TickBlend`, `levelled`, `translucentClasses` and `farToNear`
are in HEAD; R03-G17-05, R03-G19-05 and R03-G21-04 are not recorded yet. At `5a0ae5003` it is still branch B: no Swift
or GLSL source names `GhostTrail`.

## Work order and waves

| Wave | Work | Writer |
|---|---|---|
| 0 | preconditions; rows 1 … 5 (row 4 exits 1 in branch B); rulings; `<base>` fixed | lead |
| 1 (parallel, scratch copies) | A look, codes, twin; B host tests; C shaders and drawing; D simulator suites | A, B, C, D |
| 2 (only after row 4 passed) | the held share decided (below); manifest step 1 (scene target and its tests), A's files, row 6; probe, row 7; then B's file, row 8 | lead |
| 3 | rows 9 … 14, pin between 10 and 11; commit | lead |
| 4 | manifest step 2 (experience), C's and D's files, rows 15 … 20; commit, not pushed; row 21, which reads commit messages; export; row 22; push; rows 23 … 28 | lead |
| 5 | rows 29 … 39; README and testing document; converge until nothing is appended; seal and record; push | lead |

A manifest step never names a product before the file that uses it exists. Agents do not build heavily, commit, push
or tick. No source edit while a chain runs.

**First iOS compile before the push.** macOS compiles the iOS files empty, so no host row can find an error in them. The
commit of wave 4 is pushed only after row 22 exited 0 on an export of exactly that commit. `main` is shared and a push
takes every local commit with it, so nothing else is pushed between that commit and row 22. An error is fixed, committed
and exported again, and row 22 is repeated as `-r2`. The same holds for every later edit of an iOS file, a fix after
rows 23 … 25 included: build first, then push.

**The held share, decided once, right after row 4 passed** (R2, FR-012) by `held-caller`: `git grep -n -F -e "func
doorShare(" HEAD -- Packages/ExperiencesRound03/TimeLockLabyrinth/Scene`. As run on 2026-12-27, before
`ghost-present-r2`:
`git grep -n -F -e "public static func windowShare(" HEAD -- Packages/VisualCore/Sources/VisualCoreParameters`, because
R03-G20-05 had lifted the share under that name.

- **Exit 1, not committed**: `BloomPresent.opening` is written locally, no row is added and row 21 expects no output.
  R03-G20-05 is then the later gate: it lifts, and Phase Garden forwards bit for bit (§Carried forward).
- **Exit 0, committed**: this gate is the later one and lifts, in a **lift window** before manifest step 1. Agent A
  drafts the function, agent B its tests, and the lead installs them, forwards `doorShare` and writes the README
  paragraph. It starts with `contracts/held-share.md` (signature, `///` text, tests, the exact baseline lines), because
  no contract of the lift exists yet. Then the rows below, one commit, and row 21 expects exactly that commit.

A `doorShare` that lands after this decision changes nothing here: the first case stands.

| Row | argv | Expected |
|---|---|---|
| `held-api-before` | `python3 scripts/check_public_api.py` | exit 0; count N |
| `held-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter TickBlendTests` | the contract's number of tests, more than HEAD's |
| `held-api-update`, `held-api` | the first argv with `--update`, then without | N plus the contract's lines, none removed |
| `held-documented` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreParameters` | exit 0 |
| `held-other-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests` | the number of tests of its last record; its pinned look digest unchanged |
| `held-params-all` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreParametersTests` | every parameters test passes |
| `held-type-check` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | the log names `VisualCoreParameters` as compiled and holds no warning for a changed file |
| `held-readme` | `git grep -n -F -e "<function>" -- Packages/VisualCore/README.md` | one line; `<function>` is the function's name as contracts/held-share.md fixes it, because `TickBlend` alone is there already |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 of 3 steps |
| `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 of 4 steps; `<clone>` is a clone of the repository outside the Documents folder |

## CI timing

CI group g runs `PhaseGarden|MoireObservatory` (`.github/workflows/ci.yml:344`); its last mirror took 149.2 s (S).
Rule: the mirror runs alone after the last source change with the filter `ci.yml` holds then. At most 432 s is fine;
432 … 459 s is a warning in the record; above 459 s the heavier game moves to the next free letter and both groups are
measured again. No test is shortened for it. New suites compute each sweep once per process.

## Host commands, simulator matrix, device automation

Host: `swift build` and `swift test --package-path Packages/ExperiencesRound03` with the filters of §Run-checks.

| Runtime | This gate | X-R03-G21 |
|---|---|---|
| iOS 27.2 (`sim-27.2`) | rows 22 … 28, one pass | app follow-through |
| iOS 26.5 (`sim-26.5`) | none | parity, digest, stills, comparison within 2/255 |
| Devices D1, D2, D3 | none before `ImplementationLock-100` | none |

Device automation is prepared but disabled: the still and safety suites have no simulator-only code;
`migration_ledger.py guard-device` refuses them until the lock.

## Simulator route

`<export>` is a `git archive HEAD` export outside the Documents folder, `<scratch>` a folder beside it; both are
written as relative paths, and the real path appears only in an attestation's argv.

1. Commit sources and tests without pushing; refresh the export and write the commit's hash beside it; clone the ANGLE
   frameworks folder into it as R03-G19-05 does.
2. Row 22 builds once, the first compile of the iOS files; then push. Rows 23 and 24 run **without** the write switch in
   the shell: row 24 selects `PhaseGardenStillTests`, which writes files of the same names when the switch is set.
3. Row 25 runs `PhaseGardenLitStillTests` alone with `TEST_RUNNER_VC_WRITE_STILLS` set in that shell.
4. Copy the five PNGs, write `SHA256SUMS`, run rows 26 … 28.
5. Before each run `pgrep` prints no build or test. A run near 540 s is split by `--only-testing`, never extended.

## Run-checks

`python3 scripts/migration_ledger.py run-check --gate R03-G21-05 --name <name> --timeout 540 -- <argv>` (script tests:
`--timeout 900`). Relative paths only. `\|` in a cell is `|` inside one argument. Seconds are estimates. `<base>` is
the last commit that touched Phase Garden at wave 0; today `10d8407c5`.

- **A rerun of rows 23 … 25** takes the next free `-rN` in the check's name and the same suffix in `--result-name`: the
  script hands that name to `xcodebuild` as the bundle's path, and an existing bundle stops the run.
- **The export is shared.** `.export-head` is read before each of rows 22 … 26; another hash than this gate's commit
  stops the row until the export is this gate's again.
- **Row 21 reads commit messages.** A commit of another gate that only names this one is quoted, not counted as a
  failure; at the close `git show --stat` of this gate's own commits is read as well.

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden docs/apps/phase-garden` | exit 0 | < 1 |
| 2 | `model` | `python3 -I -B .autonomy/private/lead-scripts/g2105/run_all.py` | 74 of 74 checks; prediction digest `c3ca2667…443516` | 21 |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2105-pg-api-before.txt --update` | 286, 0 undocumented | < 1 |
| 4 | `ghost-present` | `git grep -n -F -e "public static func tick(at coordinate: Double, origin: Double, pitch: Double) -> Int" -e "float vc_ghostTick(highp float coordinate" HEAD -- Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources` | two lines, one Swift and one GLSL; both read (one alone also exits 0) | < 1 |
| 5 | `adopted-present` | `git grep -n -F -e "public struct TickBlend" -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" -e "public static func levelled(" HEAD -- docs/api/visualcore-public-api.txt` | four lines, read | < 1 |
| 6 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after manifest step 1 | 30 … 180 |
| 7 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenLookProbeTests` | 1 test; the six lines of contracts/motion.md §Expected probe lines, compared by reading (the probe never fails) | 20 … 150 |
| 8 | `host-build-r2` | same argv as 6 | builds with the look tests | 10 … 60 |
| 9 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenLookTests --skip PhaseGardenLookPinTests` | 23 tests pass; `PROBE pg-look-digest` printed | 15 … 150 |
| 10 | `host-look-a2` | same argv as 9 | 23 tests; the same digest | 15 … 150 |
| 11 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenLookPinTests` | 1 test; pinned digest equal | 10 … 60 |
| 12 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests` | 63 tests: the 38 of R03-G21-04 (S), 23, 1 and 1 | 130 … 220 |
| 13 | `pg-scene-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PhaseGarden/SceneTests/PhaseGardenSceneTests.swift 122 128` | exit 0: the five scene digests | < 1 |
| 14 | `scene-sources-unchanged` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/PhaseGarden/Core Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCache.swift Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneCompiler.swift Packages/ExperiencesRound03/PhaseGarden/Scene/PhaseGardenSceneTypes.swift Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenGeometryDrawing.swift` | exit 0 | < 1 |
| 15 | `pg-no-lamp-copy` | `git grep --no-index -L -F -e "albedo * base" -e "1e-5" -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift` | the file is listed | < 1 |
| 16 | `pg-no-ghost-copy` | `git grep --no-index -L -F -e "ghostFade" -e "0.5).rounded(.down)" -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomShading.swift Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift` | all three files listed, read (one alone also exits 0) | < 1 |
| 17 | `pg-no-blend-copy` | `git grep --no-index -L -F -w -e ease -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift` | the file is listed | < 1 |
| 18 | `pg-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenShaders.swift` | the file is listed | < 1 |
| 19 | `pg-no-own-pass` | `git grep --no-index -L -E -e "vcglBlendFunc\|GL_BLEND\|GL_CULL_FACE\|premultipliedAlpha" -- Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift` | the file is listed | < 1 |
| 20 | `pg-no-own-sort` | `git grep --no-index -L -E -e "\.sorted\|\.sort\(" -- Packages/ExperiencesRound03/PhaseGarden/Scene/BloomPartCodes.swift Packages/ExperiencesRound03/PhaseGarden/Experience/PhaseGardenLitDrawing.swift` | both files listed, read | < 1 |
| 21 | `shared-untouched` | `git log --stat --oneline --grep=R03-G21-05 -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | empty output, read: this gate changed no shared file | < 1 |
| 22 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds; `-r2` continues a timed-out build | 200 … 540 |
| 23 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenSceneTests/PhaseGardenLookTests PhaseGardenSceneTests/PhaseGardenLookPinTests PhaseGardenExperienceTests/PhaseGardenLookParityTests --result-name r03g2105-look-27-x` | 24 tests in the scene bundle and 5 in the experience bundle; 28 grids within 2/255, composite, 0.5 px, digest, vectors at most 32 | 60 … 300 |
| 24 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenLitSafetyTests PhaseGardenExperienceTests/PhaseGardenStillTests --result-name r03g2105-safety-27-x` (no write switch) | 12 tests (9 and the 3 flat ones); at most 3 flashes, largest change at least 0.1 (0.2807, M), fallback, 0 leaks; flat stills keep their digests, read | 60 … 300 |
| 25 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenExperienceTests/PhaseGardenLitStillTests --result-name r03g2105-stills-27-x` (write switch in the shell) | 5 tests; 5 PNGs; `lit-order`; `glow-band` at least 0.02 at the sizes of R4 (the 1,024-px draws are here only); drawn checks; pg-042 byte-equal | 40 … 300 |
| 26 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/phase-garden/stills-lit/ios27 --b docs/apps/phase-garden/stills-lit/ios27 --ids pg-001 pg-021 pg-041 pg-061 pg-081 --limit 0` | 5 stills, largest difference 0/255 | < 1 |
| 27 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/phase-garden/stills-lit/ios27 --b docs/apps/phase-garden/stills-lit/ios27 --limit 0` | `SHA256SUMS: ok (5 stills)` | < 1 |
| 28 | `g2104-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/phase-garden/stills` | exit 0 | < 1 |
| 29 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2105-pg-api.txt --update` | 0 undocumented; the count goes into the contract | < 1 |
| 30 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning that names a new file, read. `.build-typecheck` is shared and incremental, and a warning is printed only when its file is compiled: the lead touches this gate's Swift files right before the run, and each must have a newer object file in that folder afterwards (the log does not always name the sources), else the row proves nothing; iOS files are not compiled here | 10 … 180 |
| 31 | `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target PhaseGardenScene` | builds without test seams | 30 … 180 |
| 32 | `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` (alone) | 63 scene and 165 core tests of Phase Garden and at least 175 of Moire Observatory (S); at most 459 s, read from the record; above 432 s a warning | 160 … 260 |
| 33 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 34 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0 | 45 … 260 |
| 35 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 | 20 … 40 |
| 36 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 | 320 … 380 |
| 37 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 38 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded, or the read deferred and stated so | < 5 |
| 39 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | 1 |

**Rows whose exit code proves nothing alone**: 4, 5, 7, 9 … 12, 16, 20, 21, 23 … 25, 30, 32 and 38. Their output is read
and quoted in the tick. For the filtered test rows (7, 9 … 12, 23 … 25 and 32) the reason is that a filter or an
`--only-testing` name that matches nothing also exits 0: the tick quotes the line `Test run with <n> tests` of every
bundle, and a number below the table's fails the row. On the simulator XCTest prints `Executed 0 tests` beside it; that
line belongs to the other test system and says nothing. A test added later changes the number here first.

**RECORD rule.** Rows 9 and 10 print the look digest while the pin holds the text `RECORD`. The lead pins only when
both runs pass and agree, then runs row 11. The model predicts `7e22c576…7e38a35`; another value is explained first.
The comparison stands in `#if DEBUG`. Lit PNG digests are stored, not asserted. A failed check is repeated as `-r2`
after the fix, and both stay on record.

## Tests by name

Host tests are named in contracts/motion.md, simulator tests in contracts/shaders.md; every suite is Swift Testing. The
three counterexamples have `bloomNeverShrinksFirst`, `lostGardenStaysDark` and `agesAreNotIndices`. Two rules of the
test code:

- Class masks need depth. `ProjectedCoverage` has no depth test, so opaque masks come from a CPU footprint with a depth
  test, in the shape of `TimeglassFootprint` (R03-G19-05), and petal masks count only pixels with exactly one petal. The
  masks handed to `ProjectedCoverage.glowBand` name the emitting silhouettes as parts and as emitters; a second call
  with the mask of every part gives the far backdrop.
- The measuring draw for the bed and the parts behind heads is the frame without the petal parts.

## Pre-mortem — visual complexity of a temporal puzzle

*It is release day. Players say the garden is lovely, and that they cannot tell when their flowers will meet.* The
likely cause: up to 36 glass petals, three trails of beads, a rosette, two rings, arcs and a dial compete, and the
player reads the light instead of the count. Signs we would have ignored: `lit-order` passes on means while the slot
pointer covers 0 … 9 px; the rosette shines through where the sync ring should lead; the heads look alike from 5
petals up.

Prevention in this plan: only four classes may pass 0.25, and none of them outside the present bead and a won run;
petals carry age in brightness and phase in height, so the count reads without colour; the rosette stays under the
bed's cap 0.07, a quarter of every ring; every class below 4 px is printed, and one skipped in every still that holds
it fails; the lead writes one sentence per still at full size (quickstart step 6). If the heads of pg-081 cannot be
counted, `petalAlpha` rises first, then `filmShare` falls; both go through the model and the digest.

## Rulings of the lead (2026-12-26)

All recommendations R1 … R8 are accepted under the owner's standing delegation. R3, R4 and R7 stand in the spec. For
R2 the lift is decided when `doorShare` is committed; until then FR-012 stands as written.

- **R1 — GhostTrail.** Today branch B holds. **Recommend** waiting: draft now, install nothing that names it before
  R03-G20-05's lift commit. The lift commit opens wave 2. R03-G21-04's record and the green proofs of the four adopted
  pieces (R03-G17-05, R03-G19-05, R03-G20-05) are asked for at the close, T-050 (point P4). A proof that fails later
  repeats the rows here that depend on it.
- **R2 — the held share.** clamp((p − hold) ÷ (1 − hold), 0, 1) has two callers: `LabyrinthShading.doorShare`
  (planned, hold 0.75) and the opening here (hold 0.6). FR-012 says the later of the two gates to implement lifts it;
  this plan was asked not to assume a lift. Because this gate waits for R03-G20-05's window, it will probably be the
  later one. **Recommend** ruling the lift as soon as `doorShare` is committed: one function beside `TickBlend`, the
  other caller forwards bit for bit, in its own window with the reference regression. Otherwise write the opening
  locally and amend FR-012.
- **R3 — pointer.** Turning the pointer about the dial's axis cannot meet SC-004: the sphere ends up to 0.1000 away.
  **Recommend** shifting it by its turned centre; the centre's path is unchanged. Amend spec Q2 in one clause.
- **R4 — glow band.** SC-005 asks for at least 0.02 at 512 px in all five stills. The model gives 0.0101 for pg-081
  and 0.0202 for pg-041, which hold beads only. **Ruled at analyze**: all five are measured at 1,024 px,
  and SC-005 is amended. If the simulator still falls short, the value is explained, not the
  level raised. **Risk seen at analyze**: the rough raster of R03-G19-05 was 1.2 to 3 times too bright against iOS 27.2,
  and four of its five levels missed at 512 px. Divided by 3, only pg-021 of this gate would keep 0.02 at 512 px.
  At 1,024 px the model gives 0.0453 (pg-001), 0.0922 (pg-021) and 0.0613 (pg-061): research D8.
- **R5 — moving vertex stage.** Three games write their own body in the same frame. **Recommend** local here: the
  frame is already shared text, and the bodies have nothing in common.
- **R6 — corolla normals.** A scaled ring keeps its compiled, blended normals during a step. **Recommend** accepting
  it: the twin does the same, so parity holds, and the shape is right at both ends.
- **R7 — an unreachable refusal.** "Pulse plus rhythm above 0.4" cannot occur, because the field maxima add up to 0.4.
  **Recommend** keeping the guard and listing it as unreachable instead of testing it.
- **R8 — slot pointer.** It covers 0 … 9 px at 512 px in the stills, so the cue "slot in use" rests on a sector's
  brightness there. **Recommend** accepting it in the framed view and handing the pointer's size to R03-G21-06, whose
  camera comes closer.

## Carried forward

- **R03-G20-05**: when this gate wrote the opening locally, that gate lifts the held share and forwards both callers.
- **R03-G21-06**: at least 10 frames between two cuts; the pointer's legibility (R8); the petal order follows the eye
  of the play camera.
- **R03-G21-09**: shader source pins and the visual replay golden.
- **R03-G21-10**: `qualityTiers` equal to `BloomLookTable.standard.looks.count`, with its test.
- **X-R03-G21**: every iOS 26.5 run.

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| A second vertex stage | reversible motion without rebuilding meshes | a CPU rebuild costs buffers per frame |
| A flower drawn as three parts | glass must come last, light and plant must not | one part cannot be opaque and translucent |
| A third simulator suite | the still write switch must not reach the safety tests | one suite would mix writers and near 540 s |
