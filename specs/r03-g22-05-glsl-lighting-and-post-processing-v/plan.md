# Implementation Plan: R03-G22-05 — GLSL lighting and post-processing visual signature of Moire Observatory

**Branch**: `main` | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md) | **Gate**: `R03-G22-05`

**Input**: the clarified specification, the gate's own model `g2205`, the scene of R03-G22-04 and the sibling plans.
Implemented on 2026-12-27; the plan is kept as written. (M) marks a model prediction, (S) a committed source or
record, (E) an estimate. A figure only a build can give is written "after row <name>".

## Summary

Moire Observatory gets its look: bars that stay calm at every size, a board that glows where the lattices agree, stars
that nothing outshines, a hand on every offset dial, and a lattice that visibly turns before its new stars light up.

- **`MoireObservatoryScene`** (pure, host-tested): look and table, line rule, part codes, change, CPU twin.
- **`MoireObservatoryExperience`** (iOS): nine part programs and the backdrop, the lit drawing with change, glow and
  flat fallback.
- **Shared code**: none planned here. `TickBlend.windowShare` is installed by R03-G20-05 (R9) before this gate.
- **Model**: every pin of R03-G22-01 … 04 reproduced; 26 figures of the clarified spec compared, 1 differs (759 bars are
  761, R11); 60 of 60 checks; predicted look digest `4943cfa0…af4427`. Seven findings beyond the figures are rulings R1
  … R7. The checklist step added four with the same modules (research D0) and changed no encoded value.
- **Evidence**: 40 rows, of which 5 and 10 fall away (P7, P2), and `docs-r2`; interface evidence on iOS 27.2 only,
  through `<export>`; iOS 26.5 belongs to X-R03-G22.

## Technical Context

- **Language/Version**: Swift 6 strict concurrency; GLSL ES 3.00 through the shared expansion.
- **Primary dependencies**: VisualCoreScenes, Math and Simulation (present). `MoireObservatoryScene` gains
  VisualCoreShaderSource, EffectsGraph, Parameters and Diagnostics; `MoireObservatorySceneTests` the same four and
  VisualCoreTestSupport; `MoireObservatoryExperience` and its tests the same four and VisualCoreEffects (iOS only).
- **Storage**: none at run time; five PNGs and `SHA256SUMS` as evidence.
- **Testing**: Swift Testing on macOS for the pure targets; `xcodebuild_package.py` on the iOS 27.2 simulator.
- **Target platform**: iOS and iPadOS, deployment target 26.0 (constitution; `Package.swift`); macOS host for the pure
  targets.
- **Project type**: one experience inside the single app. No app target, bundle identifier, scheme or `project.yml`
  link.
- **Performance goals**: the governor's budget is 1/60 s; device cost is measured on devices only.
- **Constraints**: at most 32 uniform vectors per program (20 used, M); a frame of a change writes uniforms only; every
  simulator run under 540 s; new host tests about 45 s of test time (drafted 30 s; spec §Budgets); no test asserts
  wall-clock time; mesh and look
  digests are compared in debug builds only.
- **Scale/Scope**: 4 tiers, 5 palettes, 24 surface classes and the backdrop, 100 levels, at most 19 draws.

## Constitution Check

*Gate: passes before research; re-checked after design.*

| Principle | Before | After design |
|---|---|---|
| I Proven renderer only | pass: `LitPartDrawing` and `EffectScene` on GL ES → ANGLE → Metal | pass: no own blend or cull state (row 19); the depth mask is off for the backdrop only |
| II App-neutral public API | pass: game types stay in the game's targets | pass: the one shared candidate takes plain numbers |
| II-a Preserve the reference | pass: no shared source changes in branches A and C | pass: branch B carries the reference regression in two chunks |
| III GPU lifecycle and threads | pass: main actor, shared lifecycle | pass: loss, resize and memory warning tested with 0 leaks |
| IV Host-testable, test-first | pass: look, line rule, codes, change and twin are pure | pass: 24 named look tests; digest pinned after two agreeing runs |
| V Implementation before devices | pass: simulator only | pass |
| VI Evidence over assertion | pass: figures are tagged | pass: rows whose exit code proves nothing are named; copied model parts are named |
| VII Native, accessible UI | pass: Reduce Motion, Reduce Flashing, increased contrast, no state by colour alone | pass: R2 repairs one weak cue; audits wait for devices |
| VIII Public Apple APIs, privacy | pass: no network, tracking or private API | pass |
| IX Bounded untrusted input | pass: look, variety, codes and settings are checked before any GL call | pass: every visibility bound is a refusal; loops are constant |
| X Licensing and provenance | pass: own code over shared code, no asset | pass |
| XI One app | pass: existing targets of experience R03-G22 | pass |
| XII One purchase, no advertising | pass: no store or advertising code | pass |
| XIII Code-driven visuals and reuse | pass: every shared piece of the spec is used | pass: rows 17 … 21; the window share has one text for four gates |

## Project Structure

### Documentation (this feature)

```text
specs/r03-g22-05-glsl-lighting-and-post-processing-v/
├── spec.md, checklists/requirements.md, checklists/look.md   (exist)
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/look.md, contracts/shaders.md
├── contracts/window-share.md                     (the shared lift, for whichever gate installs it)
└── tasks.md                                      (tasks step)
```

### Source files, one writer each

`MO` = `Packages/ExperiencesRound03/MoireObservatory`.

| File | State | Writer |
|---|---|---|
| `MO/Scene/MoireObservatoryLook.swift` | new | A |
| `MO/Scene/MoireLineRule.swift` | new | A |
| `MO/Scene/MoirePartCodes.swift` (codes and `MoireChange`) | new | A |
| `MO/Scene/MoireShading.swift` | new | A |
| `MO/SceneTests/MoireObservatoryLookTests.swift` (with `MoireObservatoryLookPinTests`) | new | B |
| `MO/SceneTests/MoireObservatoryLookProbeTests.swift` | new | lead |
| `MO/Scene/MoireFootprint.swift` (tests only, under the test flag) | new | B |
| `MO/Experience/MoireObservatoryShaders.swift` | new | C |
| `MO/Experience/MoireObservatoryLitDrawing.swift` | new | C |
| `MO/ExperienceTests/MoireObservatoryLookParityTests.swift` | new | D |
| `MO/ExperienceTests/MoireObservatoryLitSafetyTests.swift` | new | D |
| `MO/ExperienceTests/MoireObservatoryLitStillTests.swift` | new | D |
| `Packages/ExperiencesRound03/Package.swift` (two steps) | edited | lead |
| `docs/apps/moire-observatory/stills-lit/ios27/` (5 PNGs, `SHA256SUMS`) | new | lead |
| `README.md`, `docs/automatedtesting.md`, spec amendments; `.github/workflows/ci.yml` only if row 33 demands it | edited | lead |
| branch B only: `TickBlend.swift`, `TickBlendTests.swift`, API baseline, VisualCore README, the forwarding caller | edited | lead |

Not edited: `MO/Core`, the three files of `MO/Scene` from R03-G22-04, `MoireObservatoryGeometryDrawing.swift`, every
`GLSL/vc/*.glsl`, and outside branch B everything in VisualCore and VisualCoreRendering.

## Component ownership (constitution II)

File and line of every shared piece: [research.md](research.md) D8.

| Component | Owning module | Package |
|---|---|---|
| `Vec3`, `Mat4`, `OrbitCamera`, `LookEncoding`, `LookConstant`, `FieldRangeCheck` | VisualCoreMath | VisualCore |
| `Palette`, `RadialGradient`, `TravellingWave`, `TickBlend` (and `windowShare`) | VisualCoreParameters | VisualCore |
| `LitLight`, `LitShading`, `GlassShading`, `UniformArrayPadding`, `GLSLLiteral` | VisualCoreShaderSource | VisualCore |
| `Mesh`, `VertexCode`, `SphereFraming`, `ProjectedCoverage` | VisualCoreScenes | VisualCore |
| `GlowSetting`, `EffectGraphDescription` | VisualCoreEffectsGraph | VisualCore |
| `FrameTimeGovernor` | VisualCoreDiagnostics | VisualCore |
| `FlashCounter` | VisualCoreTestSupport | VisualCore |
| `GLSL/vc/*.glsl`, `LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `RadialBackdropFrame`, `CodedPartCache`, `LitDrawingLifecycle`, `LitPartRenderScene`, `StillProbe` | VisualCoreRendering | VisualCoreRendering |
| `EffectScene`, `GlowLitScene` | VisualCoreEffects | VisualCoreRendering |
| look, table, codes, change and twin | none: `MoireObservatoryScene` | ExperiencesRound03 |
| pixel-width line rule | none: `MoireObservatoryScene`, one caller, plain numbers | ExperiencesRound03 |
| programs and lit drawing | none: `MoireObservatoryExperience` | ExperiencesRound03 |

## Architecture and data flow

```text
MoireObservatoryCurriculumEntry ── palette, variety ─────────┐
frame index ── beat ─────────────────────────────────┐       │
edit a → b, frame i, N ── TickBlend ── MoireChangeFrame (q, motions, weights, star shares)
                                              │      │       │
setting ── MoireSceneCache ── MoireSceneSnapshot(s) lower, upper (parts, gratings, dials, verdict)
                                   │          │      │       │
                  MoirePartCodes   │          ▼      ▼       ▼
              (coded copies,       │        uniforms per part, MoireLook (tier ← FrameTimeGovernor)
               farToNear ← eye)    ▼          │
                          CodedPartCache      ├──────► MoireShading, MoireLineRule (CPU twin; tests, parity)
                                   │          ▼
                                   └─► MoireObservatoryLitDrawing (iOS, main actor)
                                        LitPartDrawing: backdrop → board → frame → marks → field → dials
                                        → stars → tally → verdict → gratings (translucent, far to near)
                                               │ linear light, fit, sRGB, gratings premultiplied
                                               ▼
                                        EffectScene.glowWrapped (threshold, blur, add; flash limit)
                                               │ failure at any GL step
                                               └─► MoireObservatoryGeometryDrawing (flat, R03-G22-04)
```

**Call flow of one frame.** `setBeat`, `setChange` and `update` store inputs and make no GL call. A new setting asks the
cache for its snapshot and codes the parts whose mesh changed. `render` goes through the shared lifecycle to `drawLit`:
camera, view size and backdrop once, then one uniform write and one draw per part. The order of the gratings is made
when the part list is handed over (new list or an eye on another side), before the lifecycle's sync.

**End of a change.** At frame N the drawing hands over the new snapshot alone, with neutral uniforms. The picture is
then the one of a resting board, not a blend that has reached 1.

## Package dependency graph

```text
MoireObservatoryCore ──► VisualCoreMath, Simulation
MoireObservatoryScene ──► MoireObservatoryCore, VisualCoreScenes, Math, Simulation
                     + ShaderSource, EffectsGraph, Parameters, Diagnostics                               (step 1)
MoireObservatoryExperience ──► MoireObservatoryScene, Core, VisualCoreScenes, Math, Rendering (iOS)
                     + ShaderSource, EffectsGraph, Parameters, Diagnostics, VisualCoreEffects (iOS)      (step 2)
```

No arrow points from VisualCore to the game, from a Scene to Rendering, or between games; none leads to a ProjectM
module. **XcodeGen target links**: none; the app target does not link the game before its X gate.

## Decisions (ADR table)

| # | Decision | Rejected | Research |
|---|---|---|---|
| 1 | pixel size from the projection's derivative in the vertex stage | `fwidth`; one size per layer | D1 |
| 2 | every visibility bound is a refusal of the look | bounds in tests only | D2, contracts/look.md |
| 3 | rods at 0.30 | rods left out of the rule at 0.45 | D2, R1 |
| 4 | the console keeps 0.20 | a dimmer console for a case no level has | D3, R8 |
| 5 | uniforms from lower to upper setting, never from old to new | a direction inside the shares | D5 |
| 6 | stars, verdict and the changed grating drawn twice, all else once | a part per star; a mixed mesh per frame | D7 |
| 7 | a star's centre from rounding its position | a centre per vertex (more data), a uniform array of 72 centres | contracts/shaders.md |
| 8 | balls flattened to discs on their bars' front plane | shaded spheres with a hard edge | contracts/shaders.md |
| 9 | all palettes, then all backdrops; contrast values last | interleaved | data-model.md |
| 10 | glow band at 1,024 px | 256 px (0.0038 … 0.0200) | D6 |
| 11 | one window rule for four gates | one held share, three local forms | D9, R9 |
| 12 | the fringe ends half a cell beyond the outermost sky points | the whole board (228 pools without a star in 120 of 200 scenes) | D0 |
| 13 | a verdict that does not change is drawn once with share 1 | the shares of every verdict (a hoop that shrinks and grows in 256 of 391 edits) | D0, D7 |
| 14 | the aspect form of the authored camera | the scene compiler's camera (closer than every figure at 390 × 844) | contracts/look.md |

## Swift ↔ GLSL boundary and fail-closed paths

Swift owns every number. Constants are interpolated from `MoireShading`; state arrives as the uniforms of
[contracts/shaders.md](contracts/shaders.md); vertices carry position, normal and the uv.x code. No uniform buffer, no
texture beyond the shared glow's.

| Failure | Path |
|---|---|
| look or variety out of range | throws `r3-g22.look`, first field named, before any GL call; the drawing keeps its last look |
| unknown palette name, no entry, bad entry | deepfield, neutral variety |
| setting refused by the cache, also as an end of a change | `r3-g22.scene` in `sceneReason`; the previous picture is kept |
| codes of a part do not add up | that part whole and uncoded, in its dimmest class, not widened; listed in `codeReason` |
| settings that differ in more than one layer or value, another level, tier or detail row, a bad frame, N = 0, a given length outside 18 … 60, Reduce Motion, a tier step during a change | cut to the setting the change was asked to end on |
| view size or focal length not finite or below 1 | 1 pixel is taken; no division by 0 |
| unknown program class, build failure, GL throw | flat fallback, `fallbackReason`; the end setting of a running change, with the flat drawing's own camera (no aspect) |
| glow graph over the effect quota | the shared renderer passes the scene through and records the error |

## Context lifecycle

`setup` on a new context clears an old fallback; programs and renderers are built on the first frame; `resize`
rebuilds the glow targets and changes `u_view`; a context loss drops the handles and rebuilds from the coded copies,
which are CPU data; a memory warning calls `releaseGPU()`; `teardown` leaves 0 objects. All through
`LitDrawingLifecycle`.

## CPU and renderer isolation

`MoireObservatoryScene` imports no rendering module; its types are `Sendable` values without a clock. The drawing is
`@MainActor`, owns its cache and never writes to a play. Uniform values come from pure functions that host tests call.

## Numeric stability

- Resting frames are chosen by an integer frame. q is exactly 0 and 1 at the ends.
- A frame and its mirror use the same expressions on the same numbers: 59,823 of 59,823 are bit-equal (M).
- Phases are reduced with `fract` before the cosine; the arguments a x + b y + o are whole numbers at sky points and
  exact in single precision.
- A compiled bar vertex lies 0.045 from its line and the lines at least 0.447 apart, so `round` cannot pick another.
- |det J| is held above 1e-9; the width then stops at lineLimit.
- `pow` sees a base in 0 … 1. Zero normals pass the shared guard. The least luminance of a palette colour is 0.455 (M),
  so levelling divides safely.
- The fringe weight of a star is compared within 1e-9 on the host, never in a shader.

## Memory budget

Coded copies at most 1,224,224 bytes at rest on row 0 and 541,696 more in a change (M). Uniforms stay below 1 KB per
draw. Frame, depth and glow targets are those of the shared path, about 57 MB at 1,290 × 2,796 px (arithmetic of
R03-G19-05, S). The shared drawing holds at most 16 retired renderers; an edit retires up to nine, so about every second
edit rebuilds all parts once (E); R03-G22-06 measures it.

At 1,024 px the still suite draws 10 frames (5 levels, tiers 0 and 3), each before and after the glow; one host lives at
a time and masks take 1 byte per pixel.

## Quality tiers

Of the look only shimmer and glow differ (spec table), so the tooth, the lines and the fringes are the same on every
tier. The meshes follow the detail rows; the visibility rule gives the same least figures on all four (M, extra run),
and test 13 runs tiers 0 and 3. The table's count equals the scene's detail table; `Core.qualityTiers` is set to it at
R03-G22-10.

## Window share branches

Read once, right before manifest step 1 (row 4; row 5 only if the lead gives up branch A).

| Branch | State | This gate |
|---|---|---|
| A | row 4 prints one line: `windowShare` is in HEAD | calls it; row 22 shows no commit of this gate |
| B | row 4 prints nothing, row 5 prints a committed form of another gate | installs [contracts/window-share.md](contracts/window-share.md) in a lift window, then goes on as A; row 22 expects exactly that commit |
| C | both print nothing | one internal function with the same words in `MoirePartCodes.swift`; the lift is handed on |

R9 is accepted, so R03-G20-05 installs before this gate and branch A is the plan. Done on 2026-12-27: bf8f61303
installed the function, branch A was taken and `MoirePartCodes.swift` calls it. B and C stay written down for the case
that the order changes; the
lead decides that, not an agent.

Rows of branch B, in this order, each argv under the usual `run-check` prefix:

| Row | argv | Expected | s |
|---|---|---|---|
| `window-api-before` | `python3 scripts/check_public_api.py` | exit 0; count N | < 1 |
| `window-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter TickBlendTests` | 10 tests: the 6 of HEAD (S) and 4 | 5 … 90 |
| `window-api-update`, `window-api` | the first argv with `--update`, then without | N + 1, none removed | < 1 |
| `window-documented` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreParameters` | exit 0 | < 1 |
| `window-other-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <suite of the caller found by row 5>` | the number of tests of its last record; its pinned look digest unchanged | 30 … 200 |
| `window-params-all` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreParametersTests` | every parameters test passes (96 at R03-G19-05, S, and 4) | 3 … 60 |
| `window-type-check` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | the log names `VisualCoreParameters` as compiled, no warning for a changed file | 10 … 60 |
| `window-readme` | `git grep -n -F -e "windowShare" -- Packages/VisualCore/README.md` | one line | < 1 |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 of 3 steps | 30 |
| `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 of 4 steps | 81 |

## Work order and waves

| Wave | Work | Writer |
|---|---|---|
| 0 | preconditions; rows 1 … 3, 6 and 7; rulings; `<base>` fixed | lead |
| 1 (parallel, scratch copies) | A look, line rule, codes, change, twin; B host tests; C shaders and drawing; D simulator suites | A, B, C, D |
| 2 | row 4; manifest step 1 (scene target and its tests) with A's files, B's two files and the probe; rows 8 and 9 | lead |
| 3 | rows 11 … 16 and 18, pin between 12 and 13; one commit without "RECORD"; push | lead |
| 4 | manifest step 2 (experience), C's and D's files, rows 17 and 19 … 21; commit, not pushed; row 22; export; row 23; push; rows 24 … 29 | lead |
| 5 | rows 30 … 40; README and testing document; converge until nothing is appended; seal and record; push | lead |

A manifest step never names a product before the file that uses it exists. Agents do not build heavily, commit, push or
tick. No source edit while a chain runs.

**First iOS compile before the push.** macOS compiles the iOS files empty, so no host row can find an error in them. The
commit of wave 4 is pushed only after row 23 exited 0 on an export of exactly that commit; nothing else is pushed
between. An error is fixed, committed and exported again, and row 23 is repeated as `-r2`.

**Parallel work.** A and B share only contracts/look.md; C and D share contracts/shaders.md. B's sweep uses A's twin, C
interpolates A's constants: both code against the contract and are joined by the lead. No two writers touch one file.

## CI timing

CI group g runs `PhaseGarden|MoireObservatory` (`.github/workflows/ci.yml:344`); its last mirror took 277.5 s (S). This
gate and R03-G21-05 add at most 30 s each: about 340 s (E). Rule: the mirror runs alone after the last source change
with the filter `ci.yml` holds then. At most 432 s is fine; 432 … 459 s is a warning in the record; above 459 s the
heavier game moves to the next free letter (i today) and both groups are measured again. No test is shortened for it.

## Host commands, simulator matrix, device automation

Host: `swift build` and `swift test --package-path Packages/ExperiencesRound03` with the filters of §Run-checks.

| Runtime | This gate | X-R03-G22 |
|---|---|---|
| iOS 27.2 (`sim-27.2`) | rows 23 … 29, one pass | app follow-through |
| iOS 26.5 (`sim-26.5`) | none | parity, digest, stills, comparison within 2/255 |
| Devices D1, D2, D3 | none before `ImplementationLock-100` | none |

Device automation is prepared but disabled: the still and safety suites have no simulator-only code;
`migration_ledger.py guard-device` refuses them until the lock.

## Simulator route

`<export>` is a `git archive HEAD` export outside the Documents folder, `<clone>` a clone of the repository there and
`<scratch>` a folder beside them; all are written as relative paths, and the real path appears only in an attestation's
argv, never in a document. `<scratch>` holds logs and pictures that are looked at and thrown away.

1. Commit sources and tests without pushing; refresh the export and write the commit's hash into `.export-head`; clone
   `External/projectm-ios/Build/ANGLEFrameworks` into it with `cp -c -R`, as R03-G19-05 does.
2. Row 23 builds once, the first compile of the iOS files; then push. Rows 24 and 25 run **without** the write switch in
   the shell: row 25 also selects the flat still suite, which writes files when the switch is set.
3. Row 26 runs `MoireObservatoryLitStillTests` alone with `TEST_RUNNER_VC_WRITE_STILLS` set in that shell.
4. Copy the five PNGs, write `SHA256SUMS`, run rows 27 … 29.
5. Before each run `pgrep` prints no build or test. A run near 540 s is split by `--only-testing`, never extended.

## Run-checks

`python3 scripts/migration_ledger.py run-check --gate R03-G22-05 --name <name> --timeout 540 -- <argv>` (script tests:
`--timeout 900`). Relative paths only. `\|` in a cell is `|` inside one argument. Seconds without (S) are estimates.
`<base>` is the last commit that touched Moire Observatory at wave 0; today `76fd3f497`.

- **A rerun of rows 24 … 26** takes the next free `-rN` in the check's name and the same suffix in `--result-name`: an
  existing result bundle stops the run.
- **The export is shared.** `.export-head` is read before each of rows 23 … 27; another hash than this gate's commit
  stops the row until the export is this gate's again.
- **Script tests** are cited from the closing batch of the day when `git diff --stat <batch commit> -- scripts Tools` is
  empty; then rows 35 … 37 name that record instead of a run.

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/MoireObservatory docs/apps/moire-observatory` | exit 0 | < 1 |
| 2 | `model` | `python3 -I -B .autonomy/private/lead-scripts/g2205/run_all.py .` | 60 of 60 checks; look digest `4943cfa0…af4427`; prediction digest `1c8d0923…4dc1d4` | 130 (S) |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2205-mo-api-before.txt --update` | 289, 0 undocumented (S) | < 1 |
| 4 | `window-present` | `git grep -n -F -e "public static func windowShare(" HEAD -- Packages/VisualCore/Sources/VisualCoreParameters/TickBlend.swift` | one line. Run right before the install; exit 1 and nothing: the lift is not in HEAD and nothing is installed | < 1 |
| 5 | `window-callers` | `git grep -n -F -e "func doorShare(" -e "func opening(hold:" -e "func growth(hold:" -e "static func window(_" HEAD -- Packages/ExperiencesRound03/TimeLockLabyrinth/Scene Packages/ExperiencesRound03/PhaseGarden/Scene Packages/ExperiencesRound03/AuroraGeode/Scene` | falls away in branch A (P7); lines are branch B, exit 1 is branch C | < 1 |
| 6 | `adopted-present` | `git grep -n -F -e "public struct TickBlend" -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" -e "public static func levelled(" HEAD -- docs/api/visualcore-public-api.txt` | four lines, read | < 1 |
| 7 | `line-rule-callers` | `git grep -l -E -e "fwidth\|dFdx\|dFdy\|[pP]ixelsPerUnit\|[uU]nitsPerPixel\|minPixel\|linePixels" HEAD -- Packages/ExperiencesCreative Packages/ExperiencesRound02 Packages/ExperiencesRound03 Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources` | two files, `GLSLTokenizer.swift` and `GridScene.swift` (read at `e430f3136`); a look among them reopens FR-012 | < 1 |
| 8 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after manifest step 1 | 10 … 180 |
| 9 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryLookProbeTests` | 1 test; the eight lines of contracts/look.md §Expected probe lines, compared by reading | 10 … 90 |
| 10 | `host-build-r2` | same argv as 8 | falls away: row 8 builds them (P2) | 10 … 60 |
| 11 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryLook --skip MoireObservatoryLookPinTests` | 25 tests (24 and the probe); the digest printed | 20 … 90 |
| 12 | `host-look-a2` | same argv as 11 | 25 tests; the same digest | 20 … 90 |
| 13 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryLookPinTests` | 1 test; pinned digest equal | 15 |
| 14 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests` | 67 tests: the 41 of R03-G22-04 (S), 24, 1 and 1 | 130 … 200 |
| 15 | `mo-scene-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneTests.swift 70 74` | exit 0: the five scene digests | < 1 |
| 16 | `scene-sources-unchanged` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/MoireObservatory/Core Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCache.swift Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneTypes.swift Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryGeometryDrawing.swift` | exit 0 | < 1 |
| 17 | `mo-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift` | the file is listed | < 1 |
| 18 | `mo-no-lamp-copy` | `git grep --no-index -L -F -e "albedo * base" -e "1e-5" -- Packages/ExperiencesRound03/MoireObservatory/Scene/MoireShading.swift` | the file is listed | < 1 |
| 19 | `mo-no-own-pass` | `git grep --no-index -L -E -e "vcglBlendFunc\|GL_BLEND\|GL_CULL_FACE\|premultipliedAlpha" -- Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryLitDrawing.swift` | the file is listed | < 1 |
| 20 | `mo-no-own-sort-or-ease` | `git grep --no-index -L -E -e "\.sorted\|\.sort\(\|[^l]ease\(" -- Packages/ExperiencesRound03/MoireObservatory/Scene/MoirePartCodes.swift Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryLitDrawing.swift` | both files listed, read | < 1 |
| 21 | `mo-no-derivatives` | `git grep --no-index -L -E -e "fwidth\|dFdx\|dFdy" -- Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryShaders.swift` | the file is listed | < 1 |
| 22 | `shared-untouched` | `git log --stat --oneline --grep=R03-G22-05 -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | run after the iOS commit: no commit of this gate; a foreign one whose message names this gate is quoted; branch B: the lift's commit | < 1 |
| 23 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds; `-r2` continues a timed-out build | 12 … 540 |
| 24 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatorySceneTests/MoireObservatoryLookTests MoireObservatorySceneTests/MoireObservatoryLookPinTests MoireObservatoryExperienceTests/MoireObservatoryLookParityTests --result-name r03g2205-look-27-x` | 25 tests in the scene bundle and 5 in the experience bundle; 31 grids within 2/255, vertices within 0.5 px, digest, vectors at most 32 | 60 … 200 |
| 25 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryLitSafetyTests MoireObservatoryExperienceTests/MoireObservatoryStillTests --result-name r03g2205-safety-27-x` (no write switch) | 13 tests (9 and the 4 flat ones); at most 3 flashes in every 60 of 180 frames, largest change at least 0.1 (0.1281, M), fallback, 0 leaks | 30 … 200 |
| 26 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryLitStillTests --result-name r03g2205-stills-27-x` (write switch in the shell) | 5 tests; 5 PNGs; visibility on seven scenes; glow band at least 0.02 at 1,024 px and below 0.005 at tier 3; drawn checks | 40 … 200 |
| 27 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/moire-observatory/stills-lit/ios27 --b docs/apps/moire-observatory/stills-lit/ios27 --ids mo-001 mo-021 mo-041 mo-061 mo-081 --limit 0` | 5 stills, largest difference 0/255 | < 1 |
| 28 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/moire-observatory/stills-lit/ios27 --b docs/apps/moire-observatory/stills-lit/ios27 --limit 0` | `SHA256SUMS: ok (5 stills)` | < 1 |
| 29 | `g2204-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/moire-observatory/stills` | exit 0 | < 1 |
| 30 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2205-mo-api.txt --update` | 0 undocumented; the count goes into the contract | < 1 |
| 31 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning that names a new file, read. The scratch folder is shared and incremental: the folders `MoireObservatory*.build` and `ExperiencesRound03_MoireObservatory*.build` under its `out/Intermediates.noindex/ExperiencesRound03.build/Debug` are removed first, so that every file is compiled; iOS files are not compiled here | 10 … 180 |
| 32 | `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target MoireObservatoryScene` | builds without test seams | 30 … 180 |
| 33 | `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` (alone) | every test of both games; at most 459 s, read from the record; above 432 s a warning | 280 … 360 |
| 34 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 1 |
| 35 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0 | 52 (S) |
| 36 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 | 26 (S) |
| 37 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 | 340 (S) |
| 38 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 (S) |
| 39 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded, or the read deferred and stated so | < 5 |
| 40 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | < 1 |

**Rows whose exit code proves nothing alone**: 4, 6, 7, 9, 11 … 14, 20, 22, 24 … 26, 31, 33 and 39. Their output is read
and quoted in the tick. For the filtered test rows the reason is that a filter or an `--only-testing` name that matches
nothing also exits 0: the tick quotes the line `Test run with <n> tests` of every bundle, and a number below the table's
fails the row. A test added later changes the number here first.

**RECORD rule.** Rows 11 and 12 print the look digest while the pin holds the text `RECORD`. The lead pins only when
both runs pass and agree, then runs row 13. The model predicts `4943cfa0…af4427`; another value is explained first. The
comparison stands in `#if DEBUG`, as for mesh digests, whose last bits differ in an optimised build. Lit PNG digests are
stored, not asserted. A failed check is repeated as `-r2` after the fix, and both stay on record.

## Tests by name

Host tests: contracts/look.md §Host tests (24, pin 1, probe 1). Simulator tests: contracts/shaders.md §Simulator tests
(5, 9, 5). Every suite is Swift Testing. The three counterexamples have `crossingsAreNoPools`, `drawnIsNotSeen` and
`aHardLineComesAndGoes`. Rules of the test code:

- Class masks need depth. `ProjectedCoverage` has no depth test, so masks come from a CPU footprint with a depth test,
  in the shape of `TimeglassFootprint` (R03-G19-05). It stands once, in `MO/Scene/MoireFootprint.swift` (P4).
- `everyStarIsFound` draws only boxes around the caps, once per setting, and shades them for both contrast modes.
- The band of `glowBand` is the ring of 4 pixels around target caps (`ProjectedCoverage.glowBand`, a square of 9 × 9),
  without the pixels of stars and verdict.
- Pixels of rods, caps and backdrop are told apart by the CPU footprint, on the simulator too.

Requirements that no test name shows:

| Requirement | Test |
|---|---|
| visibility on tiers 0 and 3, rod bounds, caps 0.20 apart (US1-3, FR-005) | `everyStarIsFound` |
| no fringe beyond the sky's cells (FR-004) | `fringeIsOneExactlyAtTheStars`, `fringeStaysLowElsewhere`; on pixels `surfacesMatchTheTwin` |
| rings, masts and balls at least as wide as the rule, the whole soft disc of a ball (FR-003, Q4) | `barsAreWidenedOnlyWhenThin`, `verticesMatchTheTwin` |
| an unchanged verdict stays (Q7) | `starsWaitForTheLattice`, `changesAreMirrored` |
| lengths 1 … 17 and above 60 cut (FR-007) | `editsAreMirrored` |
| a cut, a tier step or Reduce Motion ends on `to`, also for an undo (FR-007) | `reduceMotionHolds` |
| dials, field, tally, records and judgement are new at frame 0 (SC-005) | `changesAreMirrored`: at frame 0 without the seam these parts equal those of the end setting |
| a refused setting keeps the picture (edge case) | `badInputKeepsThePicture` |
| increased contrast: no fringe, black backdrop (FR-004) | `tiersKeepEveryClue` |
| replay (spec §Replay) | `editsAreMirrored`, `fiveStills` |
| draw order of the gratings from both sides, a 90° turn, half a period | `onlyOneLayerMoves` |
| a new edit from the end of a running one | `changesAreMirrored` |
| a part without codes, a refused look | `badInputKeepsThePicture` |
| a zero-length normal | `everyClassHasItsLight`, `surfacesMatchTheTwin` |

## Pre-mortem — wave mathematics visual complexity

*It is release day. Players say the window is beautiful, and that they turn dials at random until something lights up.*
The likely cause: four lattices of coloured bars, a glowing board, 144 posts, marks and eight dials all speak at once,
and the board's bands, the one real clue, are read as decoration. Signs we would have ignored: the visibility rule
passes because it measures only stars; fringe light at 0.138 lies under bars of 0.12 in five layers; in motion the bands
of two mixed settings blur; nobody ever compared a setting that is nearly right with one that is far off.

Prevention in this plan: exactly one class is lightest and it is the goal; bars dim when they are widened, so a dense
sky does not turn into a wall; no crossing between the points can shine like a star; a star's pool has four times the
weight of any crossing; the lattice moves before the stars do, so cause comes before effect. The lead looks at mo-066
with one dial one step off beside its target and writes down whether the pools show which way to go (quickstart step 8).
If they do not, `fringeVeil` falls first, then `barAlpha`; both go through the model and the digest, never by eye in the
shader.

## Rulings for the lead

The lead accepted R1 … R11 as recommended on 2026-12-27 and carried them into the spec. R1 alone changes the look
digest. R9: R03-G20-05 installs the function with `GhostTrail`; the three other gates call it. The texts below are the
case for each ruling, with the numbers from before it.

- **R1 — rods.** At 0.45 a rod beside a star cap leaves 1.544 for a target star (68 caps) and 0.940 for a stray (15
  caps): the prize frame outshines what it frames. **Recommend** rodLevel 0.30 in both modes and the two rod bounds in
  the refusals. A rod then adds almost no bloom. Amend Q6, FR-005 (a fifth point of the visibility rule: 2.2 and 1.3
  beside a rod), FR-006, the state cue, the two value tables: "rods glow" becomes "rods carry the star light".
- **R2 — free and used pips.** By the spec's row both reach 0.20 on the face to the viewer, so the state cue "used pips
  brighter" is not visible. **Recommend** capping the free pip at sectorLow (0.08 against 0.20). Amend the surface
  table.
- **R3 — the 2.4 of SC-004.** It holds on the front face (2.50, 2.75 with increased contrast) and not in the mean of all
  pixels (2.33 at least). **Recommend** adding "on the face to the viewer" to SC-004 and US4-1.
- **R4 — mirrored pictures.** Q7 lets dials, field and tally show the new setting from frame 0; US4-2 and SC-005 ask for
  byte-equal pictures both ways. Both cannot hold where a dial stands. **Recommend** keeping Q7 and comparing with a
  test seam that draws dials, field and tally of one setting in both pictures. Amend US4-2 and SC-005 in one clause.
- **R5 — starOut + starIn = 1.** An undo plays the mirror, so what waits until 0.6 forward must be gone by 0.4 backward.
  **Recommend** this cross check in the schema. The values 0.4 and 0.6 already meet it.
- **R6 — capLimit.** Its range goes to 0.45, but two caps of 0.45 stand only 0.10 apart; US1-3 asks for 0.20.
  **Recommend** the range 0.26 … 0.40. The value stays.
- **R7 — N.** round(18 ÷ 1.1) = 16 lies below the field's own minimum. **Recommend** clamping N to 18 … 60. No stored
  level changes.
- **R8 — a forbidden star beside the console.** The levels alone would allow 1.200. No level brings it there: 11 levels
  come within 6 pixels, 8 of them can light the point, and all 5,696 settings that do keep at least 1.429.
  **Recommend** no change of values, one sentence in the spec, test 15, and a hand-over: R03-G22-06 must keep this view
  or repeat the count for its own.
- **R9 — window share.** Four gates, three wordings, one function. **Recommend** that R03-G20-05 installs
  `TickBlend.windowShare` in the window it opens for `GhostTrail`: no extra reference regression, and Phase Garden,
  Aurora Geode and this gate then only call it. It changes documents that are already analysed, so if the lead prefers
  to leave them, the branches here still work: the next gate that finds a committed form lifts this text, not a
  one-argument held share.
- **R10 — glow band.** The model gives 0.0364 … 0.0498 against 0.02. Sibling rasters were 1.2 to 3 times too bright.
  **Recommend** keeping the bound; if iOS 27.2 falls short, the value is explained and the bound ruled anew, and no
  level is raised, because every level is tied to a contrast.
- **R11 — 759 bars.** The model counts 761 widened bars at 256 pixels with the pixel size taken at each bar's middle.
  **Recommend** amending the two places of the spec. Nothing rests on the number.

## Carried forward

- **Done before tasks**: the model stands in `.autonomy/private/lead-scripts/g2205`, the spec holds the rulings, the
  three sibling gates carry the note of R9.
- **R03-G22-06**: at least 10 frames between two cuts; no new edit that cuts a running change sooner; at most 60 frame
  indices a second, also on a faster display; the cost of about one full rebuild per two edits; R8 for a moving camera;
  the player's camera through `camera`, and what the flat fallback shows in a view narrower than high.
- **R03-G22-07**: the increased-contrast flag in the shared `SystemAccessibility`.
- **R03-G22-09**: shader source pins and the visual replay golden.
- **R03-G22-10**: `qualityTiers` equal to `MoireLookTable.standard.looks.count`, with its test.
- **X-R03-G22**: every iOS 26.5 run.
- At the close: the open proofs of R03-G17-05 and R03-G19-05 for the adopted pieces are asked for, as the spec's exit
  gates say.

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| a vertex stage that measures pixels | lines and caps keep their size at every distance, with a CPU twin | screen derivatives have no twin and break at edges |
| three parts drawn twice in a change | the lattice turns while stars wait, without a mesh per frame | a crossfade hides which way the lattice went |
| 14 values stored twice | increased contrast is checked and digested like the normal look | a factor per class could pass a bound unseen |
| a third simulator suite | the still write switch must not reach the safety tests | one suite would mix writers |
