# Implementation Plan: R03-G23-05 — GLSL lighting and post-processing visual signature of Aurora Geode

**Branch**: `main` | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md) | **Gate**: `R03-G23-05`

**Input**: the clarified specification, the independent model `g2305`, the scene of R03-G23-04 and the sibling plans.
Implemented on 2026-12-27; the plan is kept as written, with ruling R12 of the spec added. (M) marks a model prediction,
(S) a committed source
or record, (E) an estimate. A figure only a build can give is written "after row <name>".

## Summary

Aurora Geode gets its look: a dark glass crystal with caustic lines under its rays, rays that take their colour on the
way, translucent curtains of light that let the signs behind them shine through, and a step that draws light in and out
and plays backward through the same frames.

- **`AuroraGeodeScene`** (pure, host-tested): look and table, part codes with curtain order, step and states, CPU twin.
- **`AuroraGeodeExperience`** (iOS): eight part programs and the backdrop, the lit drawing with step, glow and flat
  fallback.
- **Shared code**: no change here. `TickBlend.windowShare` comes from the lift of R03-G20-05; the red-flash count stays
  local (§Lift candidates).
- **Model**: 99 checks pass, two runs byte-equal; every accepted (C) figure of the spec is reproduced. It prints three
  findings, ruled on 2026-12-27: the verdict's frame hides its own badge (R1), the caustic lines are flattened by their
  cap (R2), the authored camera jumps when a stray verdict comes or goes (R3). R4 names the shared window share, R5 and
  R6 rule the glass albedo and the plate.
- **Evidence**: 39 run-checks; one interface pass on iOS 27.2, through `<export>`; iOS 26.5 belongs to X-R03-G23.

## Technical Context

- **Language/Version**: Swift 6 strict concurrency; GLSL ES 3.00 through the shared expansion.
- **Primary dependencies**: VisualCoreScenes, Math and Simulation (present). `AuroraGeodeScene` gains
  VisualCoreShaderSource, EffectsGraph, Parameters and Diagnostics; `AuroraGeodeSceneTests` the same four and
  VisualCoreTestSupport; `AuroraGeodeExperience` and its tests the same four and VisualCoreEffects (iOS only). The
  experience tests already have VisualCoreTestSupport.
- **Storage**: none at run time; five PNGs and `SHA256SUMS` as evidence.
- **Testing**: Swift Testing on macOS for the pure targets; `xcodebuild_package.py` on the iOS 27.2 simulator.
- **Target platform**: iOS and iPadOS, deployment target 26.0; macOS host for the pure targets.
- **Project type**: one premium experience inside the single app. No app target, bundle identifier, scheme or
  `project.yml` link; the prompt's "XcodeGen target links" are none.
- **Performance goals**: the governor's budget is 1/60 s; device cost is measured on devices only.
- **Constraints**: at most 32 uniform vectors per program (25 used, §contracts/shaders.md); at most 17 draws; a frame of
  a step changes uniforms only; every simulator run under 540 s; new host tests at most 30 s; no test asserts wall-clock
  time; mesh and look digests are compared in debug builds only.
- **Scale/Scope**: 4 tiers, 5 palettes, 19 surface cases and the backdrop, 100 levels, 311 witness edits, at most 24
  curtains, 12 rods and 4 lights.
- **Preconditions**: R03-G23-04 is recorded (S). `TickBlend`, `translucentClasses`, `farToNear` and `levelled` stand in
  the API baseline (row 4), but their gates **R03-G17-05** and **R03-G19-05** are not recorded on 2026-12-27. Their
  proofs are asked for at the close, not before. The install (window 2) waits until the `windowShare` lift of
  **R03-G20-05** is in HEAD (row 5).

## Constitution Check

*Gate: passes before research; re-checked after design.*

| Principle | Before | After design |
|---|---|---|
| I Proven renderer only | pass: `LitPartDrawing` and `EffectScene` on GL ES → ANGLE → Metal | pass: no own blend, cull or depth state (row 18) |
| II App-neutral public API | pass: game types stay in the game's targets | pass: no shared declaration added |
| II-a Preserve the reference | pass: no shared source changes | pass: no regression run is due (row 20) |
| III GPU lifecycle and threads | pass: main actor, shared lifecycle | pass: loss, resize and memory warning tested with 0 leaks |
| IV Host-testable, test-first | pass: look, codes, step and twin are pure | pass: 36 named host tests; digest pinned after two agreeing runs |
| V Implementation before devices | pass: simulator only | pass |
| VI Evidence over assertion | pass: figures are tagged | pass: rows whose exit code proves nothing are named; three misses are reported, not hidden |
| VII Native, accessible UI | pass: Reduce Motion, Reduce Flashing, no state by colour alone | pass: contrast is a test over 200 scenes; audits wait for devices |
| VIII Public Apple APIs, privacy | pass: no network, tracking or private API | pass |
| IX Bounded untrusted input | pass: look, variety and codes are checked before any GL call | pass: constant array bounds, indices clamped |
| X Licensing and provenance | pass: own code over shared code, no asset | pass |
| XI One app | pass: existing targets of experience R03-G23 | pass |
| XII One purchase, no advertising | pass: no store or advertising code | pass |
| XIII Code-driven visuals and reuse | pass: every shared piece of the spec is used | pass: rows 14 … 19; one shared window share, one lift candidate with a rule |

## Project Structure

### Documentation (this feature)

```text
specs/r03-g23-05-glsl-lighting-and-post-processing-v/
├── spec.md, checklists/requirements.md           (exist)
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/look.md, contracts/shaders.md
└── tasks.md                                      (tasks step)
```

### Source files, one writer each

`AG` = `Packages/ExperiencesRound03/AuroraGeode`.

| File | State | Writer |
|---|---|---|
| `AG/Scene/AuroraGeodeLook.swift` | new | A |
| `AG/SceneTests/AuroraGeodeLookTests.swift` (with `AuroraGeodeLookPinTests`) | new | A |
| `AG/Scene/AuroraGeodePartCodes.swift` (codes, order, step, states) | new | B |
| `AG/SceneTests/AuroraGeodeStepTests.swift` | new, not in the spec's list | B |
| `AG/Scene/AuroraGeodeShading.swift` | new | C |
| `AG/SceneTests/AuroraGeodeReadabilityTests.swift` | new | C |
| `AG/SceneTests/AuroraGeodeLookProbeTests.swift` | new | C |
| `AG/Experience/AuroraGeodeShaders.swift` | new | D |
| `AG/Experience/AuroraGeodeLitDrawing.swift` | new | D |
| `AG/ExperienceTests/AuroraGeodeLookParityTests.swift` | new | D |
| `AG/ExperienceTests/AuroraGeodeLitStillTests.swift` | new | D |
| `AG/ExperienceTests/AuroraGeodeLitSafetyTests.swift` | new | D |
| `Packages/ExperiencesRound03/Package.swift` (two steps) | edited | lead |
| `docs/apps/aurora-geode/stills-lit/ios27/` (5 PNGs, `SHA256SUMS`) | new | lead |
| `README.md`, `docs/automatedtesting.md`, spec amendments | edited | lead |

`AuroraGeodeStepTests.swift` is added so that agents A and B never share a test file. Not edited: `AG/Core`, the three
files of `AG/Scene` from R03-G23-04, `AuroraGeodeGeometryDrawing.swift`, every `GLSL/vc/*.glsl`, everything in
VisualCore and VisualCoreRendering, `.github/workflows/ci.yml`.

## Component ownership (constitution II)

| Component | Owning module | Package |
|---|---|---|
| `Vec3`, `Mat4`, `OrbitCamera`, `LookEncoding`, `LookConstant`, `FieldRangeCheck` | VisualCoreMath | VisualCore |
| `Palette`, `RadialGradient`, `TravellingWave`, `TickBlend` | VisualCoreParameters | VisualCore |
| `LitLight`, `LitShading`, `GlassShading`, `SurfaceShading`, `UniformArrayPadding`, `GLSLLiteral` | VisualCoreShaderSource | VisualCore |
| `Mesh`, `VertexCode`, `SphereFraming`, `ProjectedCoverage` | VisualCoreScenes | VisualCore |
| `GlowSetting`, `EffectGraphDescription` | VisualCoreEffectsGraph | VisualCore |
| `FrameTimeGovernor` | VisualCoreDiagnostics | VisualCore |
| `FlashCounter` | VisualCoreTestSupport | VisualCore |
| `GLSL/vc/*.glsl`, `LitPartDrawing`, `LitProgramTable`, `LitProgramUniforms`, `RadialBackdropFrame`, `CodedPartCache`, `LitDrawingLifecycle`, `LitPartRenderScene`, `StillProbe`, `ParityRun` | VisualCoreRendering | VisualCoreRendering |
| `EffectScene`, `GlowLitScene` | VisualCoreEffects | VisualCoreRendering |
| look, table, codes, curtain order, step, states, twin | none: `AuroraGeodeScene` | ExperiencesRound03 |
| programs and lit drawing | none: `AuroraGeodeExperience` | ExperiencesRound03 |

## Architecture and data flow

```text
AuroraGeodeCurriculumEntry ── palette, variety ──────────────┐
frame index ── beat ─────────────────────────────────┐       │
older 0 → newer 1, frame i, N ── TickBlend ── AuroraGeodeStep (r, m, g)
                                              │      │       │
setting ── AuroraGeodeSceneCache ── AuroraGeodeSceneSnapshot(s) older, newer (parts, records, verdict)
                                   │          │      │       │
              AuroraGeodePartCodes │          ▼      ▼       ▼
        (coded copies, marks and   │   AuroraGeodeStateUniforms, AuroraGeodeLook (tier ← FrameTimeGovernor)
         curtains of the union,    ▼          │
         farToNear ← eye)    CodedPartCache   ├──────► AuroraGeodeShading (CPU twin; host tests, parity)
                                   │          ▼
                                   └─► AuroraGeodeLitDrawing (iOS, main actor)
                                        LitPartDrawing: backdrop → ground → crystal → panes → lattice → target
                                        → sources → fans → marks → verdict → curtains (translucent, far to near)
                                               │ linear light, fit, sRGB, curtains premultiplied
                                               ▼
                                        EffectScene.glowWrapped (threshold, blur, add; flash limit)
                                               │ failure at any GL step
                                               └─► AuroraGeodeGeometryDrawing (flat, R03-G23-04)
```

**Call flow of one frame.** `setBeat`, `setStep` and `update` store inputs and make no GL call. A new setting asks the
cache for its snapshot, codes the parts whose mesh changed, and merges the union of both auroras into `marks` and
`curtains`. `render` goes through the shared lifecycle to `drawLit`: camera and backdrop once, states once, then one
uniform write and one draw per part. The curtain order is computed in `drawLit` for the eye of this frame, because
`setCamera` and the view's aspect move the eye without a new union. When the union or the permutation changed, the part
list is handed over there again, before `parts.draw`, whose own leading sync rebuilds the one part.

**One fan per light.** The older fan is drawn for p < 0.5 and the newer one from p = 0.5 on, never both. The same holds
for the verdict. So a frame of a step has at most 17 draws, as at rest.

**End of a step.** Frames 0 and N draw the resting snapshot itself through `TickBlend.restingTick`. A cut, and a new
request during a step, go to the snapshot the step was going to: the newer one, or the older one in an undo.

## Package dependency graph

```text
AuroraGeodeCore ──► VisualCoreMath, Simulation
AuroraGeodeScene ──► AuroraGeodeCore, VisualCoreScenes, Math, Simulation
                     + ShaderSource, EffectsGraph, Parameters, Diagnostics                      (step 1)
AuroraGeodeExperience ──► AuroraGeodeScene, Core, VisualCoreScenes, Math, Rendering (iOS)
                     + ShaderSource, EffectsGraph, Parameters, Diagnostics, VisualCoreEffects (iOS)  (step 2)
```

No arrow points from VisualCore to the game, none to a ProjectM module, and no new package is added.

## Decisions (ADR table)

Numbers refer to [research.md](research.md).

| # | Decision | Rejected |
|---|---|---|
| D1 | marks and curtains are two merged parts over the union of both snapshots; weights are uniforms | one part per facet (order), rebuild per frame (buffers) |
| D2 | the step's motion is a vertex stage of the game with a CPU twin | CPU rebuild per frame; matrices per piece |
| D3 | one fan per light at any share | two fans at once (rays the rules do not know) |
| D4 | the slab gets 8 facet distances in 2 vectors and 12 paths in 9; compass normals are GLSL constants | 8 planes and 12 segments as vectors (36, over the limit) |
| D5 | glass albedo 0.30 for slab and panes | an extra look field for a value nobody tunes |
| D6 | two dots diagonal, three on a diagonal, four in the corners, all on the 0.09 lattice | an equal-sided three (not the face of a die) |
| D7 | a camera per level for play and steps, the snapshot's camera for the authored stills | R3 |
| D8 | the frame drops to the bed | R1 |
| D9 | the cap of the slab follows the caustic line | R2 |
| D10 | three calls of the shared `TickBlend.windowShare` | R4 |

## Swift ↔ GLSL boundary and fail-closed paths

| Boundary | Swift side | GLSL side | On failure |
|---|---|---|---|
| constants | `AuroraGeodeShading` through `GLSLLiteral` | `AG_` constants | no second source |
| codes | `AuroraGeodePartCodes.scale` = 64 | `vc_vertexCode` | part uncoded, state "none", `codeReason` |
| states | `AuroraGeodeStateUniforms` | packed lanes, 8 × `vec4` | unknown digit draws as absent |
| look | `AuroraGeodeLook` (checked) | plain uniforms | `r3-g23.look` before any GL call |
| setting | scene cache | — | `r3-g23.scene`; the old picture stays, `sceneReason` |
| programs | `LitProgramTable` | `ag_` functions only | flat drawing, `fallbackReason` |
| glow | `GlowSetting.graph` | shared passes | scene without glow, error recorded |
| curtains without codes | — | — | drawn opaque at 0.22 without bars |
| step request | `AuroraGeodeStep.init?` | — | a given length of 1 … 19, N = 0, Reduce Motion, or snapshots that do not match: cut to the snapshot the step was going to |

Any non-finite beat, share or eye is replaced by its neutral value (0, 1, the authored eye) before it is written.

## Context lifecycle

The shared `LitDrawingLifecycle` owns programs, buffers and the fallback. Context loss: every GPU object is dropped
without a GL call and built again in the next `setup`. Resize: glow targets only. Memory warning: `releaseGPU`, coded
copies included; the next frame builds again. Each changed curtain order retires up to two renderers; the shared limit
is 16 before a sync (S), and the order changes at most once per hand-over.

## CPU and renderer isolation

`AuroraGeodeScene` imports no UIKit, GL or rendering module and is `Sendable`. The drawing is `@MainActor` and gets
snapshots by value. It never writes to `AuroraGeodePlay`; a test compares the play fingerprint before and after.

## Numeric stability

- Facts are never decided in floats. Matched, stray, dark, bead and verdict come from integer masks and records.
- `TickBlend` counts frames from the older setting both ways, so a mirrored frame has the same p, bit for bit (M: 0
  differences over 311 edits and N 20 … 27).
- A packed lane holds three base-8 digits (at most 511), exact in a 32-bit float.
- A rod's vertex at distance a from the light goes to 0.28 + (a − 0.28) · (now − 0.28) ÷ (full − 0.28); full − 0.28 is
  at least 0.427, so nothing divides by a small number. At full length the branch is skipped and the position stays.
- The bed takes (0, 1, 0) where y ≥ 0.0999, else the horizontal direction, and (0, 1, 0) on the axis.
- An absent facet has the distance 1,000 in the slab's minimum; the loop always ends at 8.

## Memory budget

| Item | Bound |
|---|---|
| coded copies, row 0, rules bound | 30,441 vertices: scene 18,981, aurora again 10,032, four more fans 1,428 (M, equal to the spec) |
| bytes at 32 per vertex | 974,112 |
| glow targets at 1,024 px, half size | two of 512 × 512 (shared pass; quota checked by its graph) |
| CPU states | below 4 kB per frame, no growth over time |

## Lift candidates

| Candidate | Callers on 2026-12-27 | Decision |
|---|---|---|
| (a) window share clamp((p − from) ÷ (to − from), 0, 1) | four looks: R03-G20-05, R03-G21-05, R03-G22-05, this gate | lifted once by R03-G20-05 as `TickBlend.windowShare(_:from:to:)`; called here, no local form |
| (b) red-flash count beside `FlashCounter` | this gate alone | local pixel check of the red share; lifted when a second look asks |

**Who lifts (a)** (ruling R9 of R03-G22-05, 2026-12-27). R03-G20-05, with `GhostTrail`, by
`specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/window-share.md`. This look calls it for its three
windows and writes no local form. The gate has no lift window and changes neither VisualCore nor VisualCoreRendering, so
no reference regression runs.

## Work order and commit windows

| Window | Work | Writer | Commit |
|---|---|---|---|
| 0 | rulings R1 … R6 and spec amendments; rows 1 … 4; `<base>` fixed | lead | documents |
| 1 (parallel, scratch copies) | A look and its tests; B codes, step and tests; C twin, readability, probe; D shaders, drawing, simulator suites | A … D | none |
| 2 | row 5; manifest step 1; files of A, B and C together; rows 6 … 9 | lead | none |
| 3 | pin; rows 10 … 15 and 19 | lead | 1: look, codes, twin and tests, pinned |
| 4 | manifest step 2; files of D; rows 16 … 18, after the commit row 20 | lead | 2: iOS files, **not pushed** |
| 5 | export of commit 2; row 21; then push; rows 22 … 28 | lead | 3: stills |
| 6 | rows 29 … 39; README and testing document; converge until nothing is appended; seal and record | lead | 4: record |

In window 1, B and C code against [contracts/look.md](contracts/look.md), D against both contracts; nobody
waits for another agent's file. A manifest step never names a product before the file that uses it exists. Agents do not
build heavily, commit, push or tick. No source edit while a chain runs.

**First iOS compile before the push.** macOS compiles the iOS files empty. Commit 2 is pushed only after row 21 exited
0 on an export of exactly that commit; the same holds for every later edit of an iOS file.

## CI timing

CI group h runs `AuroraGeode` alone (`.github/workflows/ci.yml:347`). Its last mirror took 131.8 s (S,
`R03-G23-04.ci-mirror-h`). New host tests are bounded by 30 s, so about 160 s (E), 37 % of the 432 s warning line and
35 % of the 459 s move line. No CI change is needed. The model does the 200-scene sweep in about 1 s of Python (M); the
Swift suites compute each sweep once per process in a `static let`.

## Host commands, simulator matrix, device automation

Host: `swift build` and `swift test --package-path Packages/ExperiencesRound03` with the filters of §Run-checks.

| Runtime | This gate | X-R03-G23 |
|---|---|---|
| iOS 27.2 (`sim-27.2`) | rows 21 … 28, one pass | app follow-through |
| iOS 26.5 (`sim-26.5`) | none | parity, digest, `ios26` stills, comparison within 2/255 |
| Devices D1, D2, D3 | none before `ImplementationLock-100` | none |

**Fixtures.** A drawn scene is the text `<level id> <start or target or edit n> <tier> <beat> <frame>/<N>`; the same
text gives the same scene in the model, the host tests and the simulator tests. No random input exists.

Device automation is prepared but disabled: the still and safety suites have no simulator-only code;
`migration_ledger.py guard-device` refuses them until the lock.

## Simulator route

`<export>` is a `git archive HEAD` export outside the Documents folder; the documents name it by this word only, and the
real path appears only in an attestation's argv.

1. Commit sources and tests without pushing; refresh the export; write the commit's hash beside it as `.export-head`;
   put the ANGLE frameworks folder into it as R03-G19-05 does.
2. Row 21 builds once; then push. Rows 22 … 24 run **without** the write switch in the shell.
3. Row 25 runs `AuroraGeodeLitStillTests` alone with `TEST_RUNNER_VC_WRITE_STILLS` set in that shell.
4. Copy the five PNGs by name, never the folder: the switch also writes the starts of ag-001 and ag-082 there, to be
   looked at and not stored. Write `SHA256SUMS`, run rows 26 … 28.
5. Before each run `pgrep` prints no build or test. A run near 540 s is split by `--only-testing`, never extended.

## Run-checks

`python3 scripts/migration_ledger.py run-check --gate R03-G23-05 --name <name> --timeout 540 -- <argv>` (script tests:
`--timeout 900`; they are cited from the last sibling gate instead when `git diff --stat <cited commit> -- scripts
Tools` is empty). Relative paths only. `\|` in a cell is `|` inside one argument. Seconds are estimates. `<base>` is the
last commit that touched Aurora Geode at window 0; today `31456159d`, which stored the five flat stills. With the commit
before it, `ad5c14a7c`, rows 1 and 28 fail.

- **A rerun of rows 22 … 25** takes the next free `-rN` in the check's name and in `--result-name`: an existing result
  bundle stops the run.
- **The export is shared.** `.export-head` is read before each of rows 21 … 26; another hash stops the row.

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/AuroraGeode docs/apps/aurora-geode` | exit 0 | < 1 |
| 2 | `model` | `python3 -I -B .autonomy/private/lead-scripts/g2305/run_all.py` | `99 checks, 0 missed`; look digest `605423a7…0ad07d` | 60 … 120 |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2305-ag-api-before.txt --update` | 0 undocumented; 271 public declarations printed (the baseline file has one heading line more) | < 1 |
| 4 | `adopted-present` | `git grep -n -F -e "public struct TickBlend" -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" -e "public static func levelled(" HEAD -- docs/api/visualcore-public-api.txt` | four lines, read | < 1 |
| 5 | `window-caller` | `git grep -n -F -e "public static func windowShare(" HEAD -- Packages/VisualCore/Sources/VisualCoreParameters docs/api/visualcore-public-api.txt` | exit 0, two lines: the shared function in source and API baseline. No line: nothing is installed | < 1 |
| 6 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after manifest step 1 | 30 … 180 |
| 7 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeLookProbeTests` | 1 test; the lines of quickstart §Expected probe lines, compared by reading | 10 … 150 |
| 8 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeodeLookTests\|AuroraGeodeStepTests\|AuroraGeodeReadabilityTests' --skip AuroraGeodeLookPinTests` | 34 tests pass (12, 13, 9); `PROBE ag-look-digest` printed | 15 … 150 |
| 9 | `host-look-a2` | same argv as 8 | 34 tests; the same digest | 15 … 60 |
| 10 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeLookPinTests` | 1 test; pinned digest equal | 10 … 60 |
| 11 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests` | 74 tests: the 38 of R03-G23-04 (S) and 36 | 90 … 140 |
| 12 | `ag-scene-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeSceneTests.swift 62 66` | exit 0: the five scene digests | < 1 |
| 13 | `scene-sources-unchanged` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/AuroraGeode/Core Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeScene.swift Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCache.swift Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCompiler.swift Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeGeometryDrawing.swift` | exit 0 | < 1 |
| 14 | `ag-no-lamp-copy` | `git grep --no-index -L -F -e "albedo * base" -e "1e-5" -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeShading.swift` | the file is listed | < 1 |
| 15 | `ag-no-blend-copy` | `git grep --no-index -L -F -w -e ease -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePartCodes.swift` | the file is listed | < 1 |
| 16 | `ag-no-own-sort` | `git grep --no-index -L -E -e "\.sorted\|\.sort\(" -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodePartCodes.swift Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLitDrawing.swift` | both files listed, read | < 1 |
| 17 | `ag-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeShaders.swift` | the file is listed | < 1 |
| 18 | `ag-no-own-pass` | `git grep --no-index -L -E -e "vcglBlendFunc\|GL_BLEND\|GL_CULL_FACE\|premultipliedAlpha" -- Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeLitDrawing.swift` | the file is listed | < 1 |
| 19 | `ag-no-look-copy` | `git grep --no-index -L -F -e "0.35, -0.45, 0.82" -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeLook.swift` | the file is listed: not the key that lights the bed from below | < 1 |
| 20 | `shared-untouched` | `git log --stat --oneline --grep=R03-G23-05 -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | right after the commit of the iOS files: empty output; a foreign commit that only names this gate is quoted, not counted; at the close `git show --stat` of this gate's own commits is read | < 1 |
| 21 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds; `-r2` continues a timed-out build | 200 … 540 |
| 22 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeSceneTests/AuroraGeodeLookTests AuroraGeodeSceneTests/AuroraGeodeLookPinTests AuroraGeodeExperienceTests/AuroraGeodeLookParityTests --result-name r03g2305-look-27-x` | 13 tests in the scene bundle, 5 in the experience bundle; 24 grids within 2/255, composites, 0.5 px, digest, vectors at most 32 | 60 … 300 |
| 23 | `sim-27-readable-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLitReadableTests --result-name r03g2305-readable-27-x` | 1 test over the five check scenes: 36 matched and 9 matched at least 3 : 1, 3 dark at least 2.4 : 1 | 20 … 120 |
| 24 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLitSafetyTests AuroraGeodeExperienceTests/AuroraGeodeStillTests --result-name r03g2305-safety-27-x` | 11 tests (8 and the 3 flat ones); at most 3 flashes in any 60 of 180 frames, largest change at least 0.1 (0.138, M), red share below 0.80, fallback, 0 leaks | 60 … 300 |
| 25 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeLitStillTests --result-name r03g2305-stills-27-x` (write switch in the shell) | 4 tests; 5 PNGs; `lit-order`; `glow-band` at least 0.02; dots counted; ag-021 frames 4, 11, 18 byte-equal | 60 … 300 |
| 26 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/aurora-geode/stills-lit/ios27 --b docs/apps/aurora-geode/stills-lit/ios27 --ids ag-001 ag-021 ag-041 ag-061 ag-081 --limit 0` | 5 stills, largest difference 0/255 | < 1 |
| 27 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/aurora-geode/stills-lit/ios27 --b docs/apps/aurora-geode/stills-lit/ios27 --limit 0` | `SHA256SUMS: ok (5 stills)` | < 1 |
| 28 | `g2304-stills-unchanged` | `git diff --exit-code --stat <base> -- docs/apps/aurora-geode/stills` | exit 0 | < 1 |
| 29 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2305-ag-api.txt --update` | 0 undocumented; 460 when the files hold exactly the contracts' surface (189 more than row 3); the count goes into the contract | < 1 |
| 30 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning names a new file; the lead removes `AuroraGeode*.build` and `ExperiencesRound03_AuroraGeode*.build` under `.build-typecheck/out/Intermediates.noindex/ExperiencesRound03.build/Debug` right before; each file has a newer object file afterwards, else the row proves nothing | 10 … 180 |
| 31 | `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target AuroraGeodeScene` | builds without test seams | 30 … 180 |
| 32 | `ci-mirror-h` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeode` (alone) | 250 tests: 176 core (S) and 74 scene; about 160 s, at most 432 s, read from the record | 130 … 200 |
| 33 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 34 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0 | 45 … 260 |
| 35 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 | 20 … 40 |
| 36 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 | 320 … 380 |
| 37 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 38 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded, or the read deferred and stated so | < 5 |
| 39 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | 1 |

**Rows whose exit code proves nothing alone**: 4, 5, 7 … 11, 16, 20, 22 … 25, 30, 32 and 38. Their output is read and
quoted in the tick. A filter or an `--only-testing` name that matches nothing also exits 0, so the tick quotes the line
`Test run with <n> tests` of every bundle, and a number below the table's fails the row.

**RECORD rule.** The look pin holds the text `RECORD` until rows 8 and 9 both pass and print the same digest; the lead
pins it, then runs row 10. The model predicts `605423a7…0ad07d` for the values of contracts/look.md; another value is
explained line by line first. The comparison stands in `#if DEBUG`. The five mesh digests of R03-G23-04 are debug
values too and are not pinned again. Lit PNG digests are stored, not asserted.

## Tests by name

Every suite is Swift Testing. Expected values stand in flat arrays and `for` loops, never in nested closures inside a
literal (CI type-check time). No test reads a clock.

| Suite | Tests |
|---|---|
| `AuroraGeodeLookTests` (12, host and iOS) | `tableHasFourTiers`, `encodingHasSixLines`, `digestIsStable`, `palettesMatchTheSpec`, `backdropsStayDark`, `rangesRefuseInOrder`, `jointRulesRefuse`, `paletteRedShareRefused`, `glowSoftStartRefused`, `varietyRefusedByName`, `stepAndBeatLengths`, `keyLightsTheTopNotFromBelow` (counterexample 3) |
| `AuroraGeodeLookPinTests` (1, host and iOS) | `lookDigestIsPinned` |
| `AuroraGeodeStepTests` (13, host) | `codesDecode`, `codesPastTheirRunsAreNone`, `statesEqualTheRules`, `beadsAndDotsFollowRecords`, `verdictFollowsTheRecord`, `curtainOrderIsFarToNear`, `keptCurtainsStand` (counterexample 2), `endingAndNewWeights`, `mirroredUniformsAreBitEqual`, `stubStaysInside`, `lastFrameIsTheNewerSnapshot`, `turnsTakeTheShorterWay`, `cutsWhenSnapshotsDiffer` |
| `AuroraGeodeReadabilityTests` (9, host) | `matchedBadgesReachThree`, `darkBadgesReachTwoPointFour`, `marksHideNoBadge` (counterexample 1), `verdictHidesNoBadge`, `phoneViewHolds`, `levelCameraHolds`, `capsHold`, `emittersStandAboveTheSoftStart`, `noColourIsSaturatedRed` |
| `AuroraGeodeLookProbeTests` (1, host) | `probe` (prints, never fails) |
| `AuroraGeodeLookParityTests` (5, iOS) | `surfacesMatchTheTwin` (24 grids), `compositesMatchTheTwin`, `movedVerticesProjectAlike`, `uniformVectorsStayBelow32`, `flatBedTop` |
| `AuroraGeodeLitStillTests` (4, iOS) | `writesFiveStills`, `classOrderAndGlowBand`, `dotsAreCounted`, `stepIsByteEqualBothWays` |
| `AuroraGeodeLitReadableTests` (1, iOS, in the file of the stills) | `signsAreReadable`; a suite of its own, because `--only-testing` selects suites reliably |
| `AuroraGeodeLitSafetyTests` (8, iOS) | `beatDoesNotFlash`, `alternationStaysSafe`, `redShareStaysLow`, `reduceMotionCutsAndHolds`, `reduceFlashingHalvesTheGlow`, `tiersKeepTheFacts`, `failureDrawsTheFlatScene`, `nothingLeaksAndPlayIsUntouched` |

**Checks inside the named tests**, fixed at the checklist step. No test is added, so the counts stand.

| Test | Also checks |
|---|---|
| `palettesMatchTheSpec` | the numbers of the class table that are not encoded |
| `capsHold` | the line contrast of FR-003 on tiers 0 … 2; a zero-length normal |
| `surfacesMatchTheTwin` | a zero-length normal |
| `matchedBadgesReachThree`, `darkBadgesReachTwoPointFour`, `levelCameraHolds` | 12 phases of a beat at tier 0 |
| `verdictHidesNoBadge` | the frame and the plate on at most 4 sample points in the 200 scenes |
| `keptCurtainsStand` | one level camera for every setting of a level |
| `verdictFollowsTheRecord` | the verdict's share in a step, an equal verdict, the dark mark only with its plate; `showsVerdict` false |
| `beadsAndDotsFollowRecords` | the beads and traces of a changed light |
| `cutsWhenSnapshotsDiffer` | the end of a cut in both directions; a given length of 1 … 19 |
| `alternationStaysSafe` | 180 frames built from the 21 drawn |
| `tableHasFourTiers` | governor levels 0 … 3 give the tiers |
| `varietyRefusedByName` | an unknown palette name and a missing entry |
| `statesEqualTheRules` | the three certified-impossible fixtures; at least one curtain per setting |
| `reduceMotionCutsAndHolds` | a new request during a step |
| `tiersKeepTheFacts` | the citrine target ag-006, at most 17 draw calls, a tier change during a step, the glow quota |
| `stepIsByteEqualBothWays` | at most 17 draw calls in a step |
| `failureDrawsTheFlatScene` | `sceneReason`; `codeReason` with opaque curtains |
| `nothingLeaksAndPlayIsUntouched` | release, memory warning, new context and resize redraw the same frame |
| `writesFiveStills` | each setting is reached by playing the witness moves through a new `AuroraGeodePlay` (spec §Replay) |

**Pixel checks of the stills** (row 25, at 1,024 px, shimmer and rhythm 0, before the glow unless said): class order
light, bead, ring, matched badge > rod, sign > slab under a ray (t above 0.25) > bare slab over masks of at least 4 px
outside every curtain; the bed's nearest and farthest pixel within 2/255; glow band at least 0.02 at tier 0 and below
0.005 at tier 3; far backdrop below 5 %; 1, 2 and 3 dots in ag-081 as separate regions of at least 9 px; no pure black
part. Class masks need depth: they come from a CPU footprint with a depth test (the shape of R03-G19-05), since
`ProjectedCoverage` has none.

## Pre-mortem — Crystal solids visual complexity

*It is release day. Players love the aurora and give up at level ten: they cannot tell which sign is still missing.*
The likely cause: 16 curtains, 14 badges, 9 rods with their marks, folded lines on the floor, a ring and a frame all
speak at once, and the one thing the player needs, the dim badge without a curtain, is the darkest sign in the picture.
Signs we would have ignored: every contrast test passes on means while the verdict's own frame covers the badge it
points at (it did, before the model looked, R1); the caustics are tuned up until the floor is brighter than the signs;
the stills are all solved boards, so nobody looks at an unsolved one.

Prevention in this plan: contrast is tested for all 1,632 badges with every opaque piece as an occluder, on every tier,
over a beat and on a phone view; the floor is capped at 0.10 and every sign at 0.25; two unsolved scenes, the starts of
ag-001 and ag-082, are drawn and looked at beside the five stills (quickstart step 6); a class skipped in all stills
fails. If ag-081 still reads as noise, `causticShare` falls first, then `rodLevel`; both go through the model and the
digest, and no badge level is touched.

## Rulings asked of the lead

**Ruled on 2026-12-27: all six as recommended** and written into the spec (§Session 2026-12-27, plan). The text below is
the case for each; "as specified" and "the spec" mean the text before the rulings.

- **R1 — the verdict's frame hides its own badge.** As specified (y 0.20 … 0.26, 0.06 above the badge) the frame covers
  3 to 5 of the 9 sample points: 83 of 343 dark badges fall below 2.4 : 1, the least is 1.89, 12 are hidden on more than
  4 points (M). ag-001's start, a check scene of SC-003, is one of them (2.33). Rods, lights, dots, panes and the slab
  hide none. **Recommend** lowering the frame by 0.10 in the vertex stage, onto the bed like the ring (constant
  `frameDrop` 0.10): then 0 miss, least matched 3.24, dark 2.43. Meshes and pins stay. Amend FR-005, FR-006 and the
  constants. Rejected: scaling it by 1.4 (35 miss: it reaches the neighbours); leaving it out of SC-003.
- **R2 — caustic lines are flattened by their own cap.** The slab's cap 0.04 + 0.06 t is reached with and without the
  line, so at a trace's centre the lines have a contrast of 1.00 at every causticGlow in citrine, quartz and tourmaline;
  at causticGlow 1.2 amethyst reaches 1.09 and obsidian 1.17 (M). FR-003 is met, but the caustics are hardly seen.
  **Recommend** letting the cap follow the line: 0.04 + 0.06 · t · line. Contrast 1.24, 1.32 and 1.40 at causticGlow
  0.8, 1.0 and 1.2; every cap of FR-003 still holds.
- **R3 — which camera does a step use?** `AuroraGeodeSceneCompiler.camera` follows the snapshot's height, and a stray
  verdict is 1.225 high instead of 1.065. At such a step the view centre moves by up to 4.4 px at 1,024 px (M), so kept
  curtains jump. **Recommend** one camera per level for play, steps and safety draws, its top fixed at the largest of
  1.225 and the pips' top; the authored still camera stays for stills and SC-003. The readability limits hold in both
  (M). R03-G23-06 takes the level camera as the centre of its orbit.
- **R4 — window share.** Replaced on 2026-12-27: R03-G20-05 lifts `TickBlend.windowShare`; this gate calls it.
- **R5 — glass albedo.** The spec names none for slab and panes. **Recommend** 0.30, the siblings' lamp albedo, as a
  constant; both classes reach their caps almost everywhere, so it shows mainly at obsidian's slab (0.036, M).
- **R6 — the plate's thickness.** "1.6 times as wide": **recommend** scaling width only (depth 0.05, top 1.415, below
  the mark's lower face 1.435). It hides some badge on more than 4 points at 6 of 224 stray places, 7 with a thicker
  plate; the spec's 1 came from a flat outline (M). In the 200 scenes no plate hides a badge; FR-005 asks for that and
  for no more.

**Risks without a ruling**: the glow band is 0.026 … 0.033 (M), but the sibling ray cast was 1.2 to 3 times too bright
against iOS 27.2, and divided by more than 1.3 ag-081 would miss 0.02. Then the value is explained and no level is
raised (checklist note). The solved ring is the largest emitter; the start of ag-082 without a ring gives 0.015. The bed
varies by 1.85/255 over its whole top against a limit of 2 between two pixels, because the highlight is white.

## Carried forward

- **R03-G23-06**: at least 20 frames between two step starts, at least 10 between two cuts; at most 60 frame indices a
  second, also on a faster display; the level camera of R3 as the centre of the orbit.
- **R03-G23-07**: when `showsVerdict` is true.
- **R03-G23-09**: shader source pins; visual replay golden, seed `11a4807c47d0`.
- **R03-G23-10**: four `qualityTiers`, equal to `AuroraGeodeLookTable.standard.looks.count`, with its test.
- **X-R03-G23**: every iOS 26.5 run.
- **The second look that asks**: the red-flash count.

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| Three vertex stages (lanes, source, fan and verdict) | reversible motion and lifted marks without touching pinned meshes | a CPU rebuild costs buffers per frame and breaks five digests |
| The aurora drawn as two parts | glass must come last, signs must not | one part cannot be opaque and translucent |
| A fourth host suite | one writer per file | two agents would share a test file |
