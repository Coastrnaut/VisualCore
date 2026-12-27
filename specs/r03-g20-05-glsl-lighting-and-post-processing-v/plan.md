# Implementation Plan: R03-G20-05 — GLSL lighting and post-processing visual signature of Time-Lock Labyrinth

**Branch**: `main` | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md) | **Gate**: `R03-G20-05`

**Input**: the feature specification (clarified 2026-12-26), the independent model `g2005`, and the plan of R03-G19-05
as the pattern. Written before the build; what was built is in the repository since
`0a78e7fcc` (scene) and `bdb883507` (iOS files), and tasks.md records every run.

## Summary

Time-Lock Labyrinth gets its look: a brass labyrinth in a deep night, the whole run as ghost trails with the past below
and the future above, doors that roll into lit lintels, dials that pulse with their slots, and a step between two ticks
that plays the same frames forward and back. The scene compiler of R03-G20-04 is not edited.

- **Lift**: `GhostTrail` with `vc/ghosttrail.glsl` (clarify Q1; [contracts/ghost-trail.md](contracts/ghost-trail.md)),
  +5 API lines, and the forwarding in Pendulum Timeglass. It waits for the record of R03-G19-05; that gate's files are
  committed since `ca7d9fdf2`.
- **`TimeLockLabyrinthScene`** (pure, host-tested): look and table, part codes with present and states, the CPU twin.
- **`TimeLockLabyrinthExperience`** (iOS): nine GLSL part programs and the backdrop, the lit drawing with steps,
  translucent panes, glow and flat fallback.
- **Evidence**: 49 run-checks; interface evidence on iOS 27.2 only, through `<export>`; iOS 26.5 at X-R03-G20.
- **Model**: 108 spec figures compared, 0 self-checks failed of 220; it contradicted the clarified spec in three places
  (R1 … R3), corrected at the checklist step.

## Technical Context

- **Language/Version**: Swift 6 strict concurrency; GLSL ES 3.00 through `ShaderBundle.visualCoreIncludes`; no
  `#version` line in game sources.
- **Primary dependencies**: VisualCoreScenes, Math and Simulation (present). `TimeLockLabyrinthScene` gains
  VisualCoreShaderSource, EffectsGraph, Parameters and Diagnostics; its tests also VisualCoreTestSupport; the Experience
  target and its tests the same four and VisualCoreEffects (iOS only).
- **Storage**: none at run time; five PNGs and `SHA256SUMS` as evidence.
- **Testing**: Swift Testing on macOS for the pure targets; `xcodebuild_package.py` on the iOS 27.2 simulator.
- **Target platform**: iOS and iPadOS 26.5 and later; macOS host for the pure targets.
- **Project type**: one experience inside the single app; no app target, bundle identifier or XcodeGen change.
- **Performance goals**: a budget of 1/60 s handed to the governor; device cost measured on devices only.
- **Constraints**: ≤ 32 uniform vectors per program (largest declared 20); ≤ 32 draws; a frame of a step changes
  uniforms only; every run under 540 s; new host tests ≤ 30 s of test time.
- **Scale/Scope**: 4 tiers, 5 palettes, 22 surface classes and the backdrop, 100 levels, horizon ≤ 120.

## Constitution Check

*Gate: passes before research; re-checked after design.*

| Principle | Result |
|---|---|
| I Proven renderer only | pass: shared `LitPartDrawing` on GL ES → ANGLE → Metal; no second renderer; nothing in `Vendor/angle` or `External/projectm-ios` changes |
| II App-neutral public API | pass: `GhostTrail` names ticks and weights only; game types stay in the game; no ProjectM type |
| II-a Preserve the reference | pass: `reference-1` and `reference-2-x` (seven steps in two chunks) after the lift |
| III Explicit GPU lifecycle and thread ownership | pass: all GPU objects through the shared lifecycle; the drawing is main-actor; §Context lifecycle |
| IV Host-testable logic, test-first | pass: look, codes, states and twin are pure and host-tested; frame index, tick and curriculum are the only inputs |
| V Implementation before devices | pass: no device step; `guard-device` stays closed |
| VI Evidence over assertion | pass: run-checks, a pinned digest after two agreeing runs, predictions marked as such |
| VII Native, accessible UI | pass: every state has a cue without colour; flashes counted, Reduce Motion and Reduce Flashing; R3 bounds the pace |
| VIII Public APIs, privacy, truthful capabilities | pass: public APIs only, no data collected; simulator evidence is not called device evidence |
| IX Bounded untrusted input | pass: every look field, variety value, palette name and frame is checked; shader loops have constant bounds |
| X Licensing and provenance | pass: own code over shared code; no asset |
| XI One app and stable identity | pass: sources in the existing game targets |
| XII One purchase, no advertising | pass: premium entitlement untouched; no advertising or tracking code |
| XIII Code-driven visuals and reuse | pass: GLSL over procedural meshes; one lift with two callers; the pointer path reuses `Mat3.rotation` (R4) |

Re-check after design: unchanged (pass). Two complexity items (§Complexity Tracking).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g20-05-glsl-lighting-and-post-processing-v/
├── spec.md, checklists/requirements.md          (exist)
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/look.md, contracts/shaders.md, contracts/ghost-trail.md
└── tasks.md                                      (tasks step)
```

### Source files, one owner each

`TL` = `Packages/ExperiencesRound03/TimeLockLabyrinth`, `PT` = `Packages/ExperiencesRound03/PendulumTimeglass`, `VC` =
`Packages/VisualCore`, `VR` = `Packages/VisualCoreRendering`.

| File | State | Owner |
|---|---|---|
| `VC/Sources/VisualCoreShaderSource/GhostTrail.swift` | new | A |
| `VC/Tests/VisualCoreShaderSourceTests/GhostTrailTests.swift` | new | A |
| `VR/Sources/VisualCoreRendering/GLSL/vc/ghosttrail.glsl` | new | A |
| `VR/Tests/VisualCoreRenderingTests/GhostTrailParityTests.swift` | new | A |
| `PT/Scene/TimeglassShading.swift`, `PT/Scene/TimeglassPartCodes.swift`, `PT/Experience/PendulumTimeglassShaders.swift` (forwarding) | edited | A, handed over as a patch; the lead applies it |
| `TL/Scene/TimeLockLabyrinthLook.swift` | new | B |
| `TL/Scene/LabyrinthPartCodes.swift` | new | B |
| `TL/Scene/LabyrinthShading.swift` | new | B |
| `TL/SceneTests/TimeLockLabyrinthLookTests.swift` (with the pin suite) | new | C |
| `TL/Experience/TimeLockLabyrinthShaders.swift` | new | D |
| `TL/Experience/TimeLockLabyrinthLitDrawing.swift` | new | D |
| `TL/ExperienceTests/TimeLockLabyrinthLookParityTests.swift` | new | A (after the lift) |
| `TL/ExperienceTests/TimeLockLabyrinthLitStillTests.swift` | new | A (after the lift) |
| `TL/ExperienceTests/TimeLockLabyrinthLitSafetyTests.swift` | new | A (after the lift) |
| `TL/SceneTests/TimeLockLabyrinthLookProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/Package.swift` (two steps: scene targets, then experience targets) | edited | lead |
| `VR/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (one include entry) | edited | lead |
| `docs/api/visualcore-public-api.txt`, `VC/README.md`, `VR/README.md` | edited | lead |
| `docs/apps/time-lock-labyrinth/stills-lit/ios27/` (5 PNGs, `SHA256SUMS`) | new | lead |
| `README.md`, `docs/automatedtesting.md`, spec amendments, `.github/workflows/ci.yml` (only if row 41 demands it) | edited | lead |

Not edited: `TimeLockLabyrinthScene.swift`, `TimeLockLabyrinthSceneCompiler.swift`,
`TimeLockLabyrinthGeometryDrawing.swift`, the Core, and every existing `GLSL/vc/*.glsl`.

## Architecture and data flow

```text
LabyrinthCurriculumEntry ── palette, variety ──────────────┐
frame index ── beat ───────────────────────────────┐       │
step a → b, frame i, N ─ TickBlend ─ LabyrinthPresent      │
   (VisualCoreParameters)     (tick, share)  │     │       │
                                             ▼     │       │
patterns, tick ─ LabyrinthSceneCache ─ LabyrinthSceneSnapshot a, and b during a step
                                 │           │     │       │
              LabyrinthPartCodes │           ▼     ▼       ▼
              (coded copies,     │   LabyrinthStateUniforms, LabyrinthLook (tier ← FrameTimeGovernor)
               frame and pane)   ▼           │
                       CodedPartCache        ├───► LabyrinthShading + GhostTrail (CPU twin; host tests, parity)
                                 │           ▼
                                 └─► TimeLockLabyrinthLitDrawing (iOS)
                                      LitPartDrawing: backdrop → board → route → doors → dials → echoes
                                      → bodies → cursor → verdict → panes (translucent, far to near)
                                             │ linear light, fit, sRGB
                                             ▼
                                      EffectScene.glowWrapped (threshold, blur, add; flash limit)
                                             │ failure at any GL step
                                             └─► TimeLockLabyrinthGeometryDrawing (flat, R03-G20-04)
```

**Call flow of one frame.** `setBeat`, `setTransition` or `update` store inputs (no GL). A new tick or pattern set asks
the cache for its snapshot, codes the parts whose mesh changed and hands the list to `LitPartDrawing`. `render` → shared
lifecycle → `drawLit`: camera and backdrop frame once, states once, then one uniform write and one draw per part.

**A step.** The list is snapshot a's, plus the pane parts that only snapshot b holds; it stays the same for frames 1 …
N − 1. A pane at closure 0 is moved out of the clip volume instead of being removed, so no renderer is built mid-step.

**End of a step.** Frame 0 and frame N rest on tick a and a + 1 (`TickBlend.restingTick`): that tick's own snapshot is
drawn unmoved, in both directions, so mirrored frames stay byte-equal at the ends too.

## Package dependency graph

```text
VisualCoreShaderSource (GhostTrail) ◄── PendulumTimeglassScene
        ▲      ▲
        │      └── VisualCoreRendering (vc/ghosttrail.glsl), VisualCoreEffects (iOS) ◄──┐
        │                                                                               │
VisualCoreMath, Parameters (TickBlend), Scenes, EffectsGraph, Diagnostics, Simulation   │
        ▲                                                                               │
        └── TimeLockLabyrinthScene ──► TimeLockLabyrinthCore                            │
                    ▲                                                                   │
                    └── TimeLockLabyrinthExperience ────────────────────────────────────┘
```

No edge from a Core to a Scene, from a Scene to Rendering, or between games. **XcodeGen**: no target link is added; the
app target does not link the game before its X gate.

## Decisions (ADR table)

| # | Decision | Rejected | Research |
|---|---|---|---|
| 1 | Lift `GhostTrail`; the band rule takes a scalar, an origin and a signed pitch | an axis argument; a copy until the third caller | D0, D1 |
| 2 | Pointers shifted by their turned centre, computed on the CPU | turning the sphere (its vertices miss the next mesh by up to 0.1000); a lifted turn helper | D4, R4 |
| 3 | Nine part programs, one gate per draw | one über-program; gate arrays in every program | D6 |
| 4 | Pane and frame are two parts from one coded door | a translucent whole door (posts would blend) | D5 |
| 5 | Panes last, far to near by gate cell; order fixed per snapshot set | sorting per frame (the camera does not move) | D5 |
| 6 | A pane at closure 0 leaves the clip volume | removing the part mid-step; a zero-height sheet | D5 |
| 7 | Closed sectors capped at 0.25 · closedShade | the cap 0.25, which open sectors share | D3, R1 |
| 8 | Weights that a frame shares are multiplied on the CPU (breath) | a rhythm uniform in five programs | D6 |
| 9 | `doorShare` stays local; lift candidate at R03-G21-05 | a lift with one caller | D0 |
| 10 | iOS 27.2 through the export; stills in their own run | in-repository runs (they hang) | D12 |

## Swift ↔ GLSL boundary and fail-closed paths

Swift owns every number: constants are interpolated from `LabyrinthShading`, state arrives as the uniforms of
[contracts/shaders.md](contracts/shaders.md), vertices carry position, normal and the code in uv.x. No uniform buffer,
no texture beyond the shared glow's. The precise functions are declared in [contracts/look.md](contracts/look.md).

| Failure | Path |
|---|---|
| look out of range | throws `r3-g20.look`, first field in research D8's order named; before any GL call, so the drawing keeps its last look |
| unknown palette name, no entry, an entry's variety value out of range | nocturne; neutral variety (`init(entry:)` never throws, the throwing initialiser names the refusal) |
| tick, patterns or tier refused by the cache | `sceneReason`; previous picture kept |
| part codes do not add up | that part `VertexCode.uncoded` with its count or coded flag 0 (route −1, dial L −1): the non-emitting class, no motion; an unsplit door is opaque; `codeReason` |
| step not adjacent, frame outside 0 … N, N = 0, a given length of 1 … 15, Reduce Motion | cut to the end tick |
| the two snapshots of a step do not match | the drawing cuts to the end tick; the state builder alone, without a matching upper snapshot, rests on the lower tick |
| echo coordinate without a tick | −1, never a tick of the run: presence 0, so no emission; the weight follows the distance; no compiled echo reaches this |
| a pane whose door mesh has no code 3 | no pane part; the lintel still tells the state |
| program or buffer build fails, draw throws | flat fallback, `fallbackReason` |
| unknown program class, or an include that cannot be expanded | `programSource` does not throw: `#error` source, so a build failure, so the fallback |
| glow graph over the effect quota | shared renderer passes the scene through and records the error |

## Context lifecycle

`setup` (new context) clears a former fallback; renderers and programs are built on the first frame; `resize` rebuilds
the glow targets; a context loss drops GPU handles and rebuilds from the coded copies (CPU data, kept); a memory warning
calls `releaseGPU()`; `teardown` leaves 0 objects. All through `LitDrawingLifecycle`. Tests: release, recreate, resize
to 128 px and back, memory warning; each redraws the first frame byte for byte.

## CPU and renderer isolation

`TimeLockLabyrinthScene` imports no rendering module; its types are `Sendable` values without a clock. The drawing is
`@MainActor`, owns its cache and never writes to a play: the test compares the play fingerprint before and after.
Uniform values are computed by pure functions that host tests call; only the writers are main-actor.

## Numeric stability

- `restingTick` avoids comparing a floating τ with an integer; the share is exactly 0 at rest.
- `ease` gives 0 and 1 exactly at the ends; the closure is exactly c_a up to p = doorHold and c_b at p = 1.
- The pane's normal is (n.x, n.y ÷ c, n.z) for c > 0, normalised in the fragment; c = 0 never divides.
- Across coordinates are clamped to slot 0 … L − 1, so a rounded edge never reads slot L. The parity grid keeps its
  points off slat borders, where one ulp decides the class.
- Echo bands keep a margin of 0.1 of a tick (an echo reaches 0.4); `highp` is forced in every stage.
- Luminance divisions use the shared guard; the smallest palette luminance is 0.276.
- `pow` in the ghost fade sees 1 − t in 0 … 1 and exponent 1.5. No sine runs on the GPU for motion.
- Mesh digests may differ in Release (optimised sine); look and scene pins are compared in debug only.

## Memory budget

At 1,290 × 2,796 px [E, the arithmetic of the siblings]: scene target about 14 MB, colour and depth about 29 MB, tier 0
blur targets about 14 MB. Coded copies are at most 566,016 bytes on row 0 with every rules maximum, plus the panes'
291,840 bytes, because frame and pane each keep all vertices of their door. A step holds two snapshots; parts equal in
both are shared by the cache. Under 1 KB of uniforms per draw. About 58 MB, all GPU memory released on a memory warning.
The quota test covers 2,048 × 2,732 px on every tier.

## Quality tiers

`LabyrinthLookTable.standard.looks.count` is 4; a host test compares it with `LabyrinthSceneDetail.table.count` and with
the governor's level count. No experience core exists yet: the gate that adds it declares `qualityTiers` from this
table. Carried forward in tasks.md so that the presenter's levels cannot differ.

## Behaviour with the neighbouring lifts

| Piece | State today | This gate |
|---|---|---|
| `levelled`, `translucentClasses`, `farToNear`, `TickBlend` | in the repository | used unchanged; row 3 proves all four before the install |
| Pendulum Timeglass's look (R03-G19-05) | committed since `ca7d9fdf2`, record open | the lift and its forwarding wait for the record; the game files may be drafted meanwhile |
| R03-G21-05 (Phase Garden) | tasks written | third caller of `GhostTrail` with a plan radius; needs no change of the declarations. This look is committed before Phase Garden's (P2), so the held share is that gate's lift. If the order turns, T-034 stops the install, this gate writes `contracts/held-share.md` with the text and the eleven checks of T-R03G2105-028 … -032, callers exchanged, and adds the rows here |
| Another gate's open lift | the API baseline moves | counts are quoted as N and N + 6 only (A21) |

## Pre-mortem — visual complexity of a temporal puzzle

*It is release day and players say the picture is beautiful but they cannot tell which door is open now.* The most
likely cause: at 256 px a lit lintel is 6 … 16 pixels, while path, sweeps and up to three sentinels fill the middle of
the picture; a past echo in the door light sits beside a lintel of the same colour; and a closed pane at opacity 0.55
looks like air. Signs we would have ignored: `lit-order` passes on means while the open lintel is printed as skipped;
the five stills hold no unwalked tile, no dim goal and no contact, so those classes were never compared.

Prevention in this plan: only five classes may exceed 0.25; the pane's absence is the first cue and the lintel the
second; order is measured at 512 px and also on the drawn checks that hold the missing classes (R6); a class skipped in
every scene that holds it fails the test; the lead looks at each still at full size and records one sentence per still,
naming each door's state from the picture before reading the record. If a door cannot be read, `panelAlpha` rises first
(within 0.2 … 0.8), then `pathShare` falls; each change goes through the model and the digest.

## Host commands, simulator matrix, device automation

Host: `swift build` and `swift test --package-path Packages/ExperiencesRound03` or `Packages/VisualCore` with the
filters of §Run-checks. Fixtures: the stored curriculum JSON and the existing test levels; no new fixture file.

| Runtime | This gate | X-R03-G20 |
|---|---|---|
| iOS 27.2 (`sim-27.2`) | rows 14 … 17 and 31 … 36 | app follow-through |
| iOS 26.5 (`sim-26.5`) | none | parity, stills, digest, cross-runtime ≤ 2/255 |
| Devices D1, D2, D3 | none before `ImplementationLock-100` | none |

Device automation is prepared but disabled: the still and safety suites have no simulator-only code and can run in the
device campaign; `migration_ledger.py guard-device` refuses them until the lock.

## Simulator route

`<export>` and `<clone>` are relative paths from the repository root to a `git archive HEAD` export and an APFS clone
kept outside ~/Documents. The real relative path appears only in an attestation's argv.

1. Commit sources and tests; extract `git archive HEAD` into the export, or refresh changed files only.
2. APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` into the same place in the export.
3. Row 31 builds; rows 14, 15, 32 and 33 run **without** the write switch, unset in that shell.
4. Rows 16 and 34 each run one lit still suite alone with `TEST_RUNNER_VC_WRITE_STILLS` set in that shell to the
   absolute path of an output folder: for row 16 a scratch folder, never Pendulum's stored one; for row 34 the export's
   `docs/apps/time-lock-labyrinth/stills-lit/ios27`. Never together with a flat still suite: both write `<level>.png`.
5. Copy the five PNGs into the repository, write `SHA256SUMS`, run rows 35 and 36.
6. Before each run `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing. A run near 540 s is
   split by `--only-testing`, never extended.

## Run-checks

`python3 scripts/migration_ledger.py run-check --gate R03-G20-05 --name <name> --timeout 540 -- <argv>` (script tests:
`--timeout 900`). Argument lists only; relative paths only; `\|` in a table cell is `|` inside one argument. Absence
checks use `git grep --no-index -L` (exit 0 when the file lacks every pattern). Times are estimates. `<t001 commit>` is
the last commit that touched the paths of row 1 when T-001 runs (`32cb0603b` at analyze time, P14), `<scratch>` a
relative path to a scratch folder. `<lift commit>` is the commit of the lift.

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <t001 commit> -- Packages/ExperiencesRound03/TimeLockLabyrinth docs/apps/time-lock-labyrinth` | exit 0 | < 1 |
| 2 | `model` | `python3 -I -B .autonomy/private/lead-scripts/g2005/run_all.py .` | prediction digest `28f8c842…5a72d`; "0 self-checks failed of 220" | 15 |
| 3 | `awaited-pieces` | `git grep -n -E -e "func levelled\|vec3 vc_litLevelled\|var translucentClasses\|func farToNear\|struct TickBlend" -- Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources` | five lines, all five read (one line alone also exits 0) | < 1 |
| 4 | `api-before` | `python3 scripts/check_public_api.py` | "undocumented: 0"; count N recorded; between two lift windows | 0.5 |
| 5 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2005-tl-api-before.txt --update` | 292 (gitignored file) | 0.1 |
| 6 | `host-ghost` | `timeout 540 swift test --package-path Packages/VisualCore --filter GhostTrailTests` | 6 tests pass | 10 … 60 |
| 7 | `host-shader-source-all` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` | every test of the bundle passes | 20 … 60 |
| 8 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreShaderSource` | 0 undocumented | 1 |
| 9 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files | 10 … 60 |
| 10 | `api-update` | `python3 scripts/check_public_api.py --update` | the 5 lines of contracts/ghost-trail.md and `windowShare` (A21) added, none removed | 0.5 |
| 11 | `api` | `python3 scripts/check_public_api.py` | N + 6; "undocumented: 0" | 0.5 |
| 12 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 steps pass | 25 … 60 |
| 13 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 steps pass | 30 … 90 |
| 14 | `ghost-parity-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/GhostTrailParityTests VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/SurfaceShaderParityTests --result-name r03g2005-ghost-27-x` | `PROBE ghost-parity` ≤ 2/255, ticks byte-equal; the new include compiles alone and together; 0 leaks | 60 … 180 |
| 15 | `pt-look-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests/PendulumTimeglassLookPinTests PendulumTimeglassExperienceTests/PendulumTimeglassLookParityTests --result-name r03g2005-pt-look-27-x` | Pendulum's digest and grids as before the forwarding | 60 … 540 |
| 16 | `pt-stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassLitStillTests --result-name r03g2005-pt-stills-27-x` (write switch to `<scratch>/pt-stills`) | 5 PNGs in the scratch folder | 60 … 200 |
| 17 | `pt-stills-equal` | `python3 scripts/compare_stills.py --a <scratch>/pt-stills --b docs/apps/pendulum-timeglass/stills-lit/ios27 --ids pt-001 pt-021 pt-041 pt-061 pt-081 --limit 0` | 5 stills, maxdiff 0/255; else the GLSL half is reverted | < 1 |
| 18 | `pt-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests` | every suite passes; look digest unchanged | 110 … 200 |
| 19 | `pt-no-ghost-copy` | `git grep --no-index -L -F -e ghostFade -- Packages/ExperiencesRound03/PendulumTimeglass/Scene/TimeglassShading.swift Packages/ExperiencesRound03/PendulumTimeglass/Experience/PendulumTimeglassShaders.swift` | both files listed (shaders not, if its half was reverted) | < 1 |
| 20 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after the manifest edit; planned repeat `host-build-r2` | 30 … 180 |
| 21 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthLookProbeTests` | run lengths and totals per detail row, echo bands, door spans, camera, projected sizes at 256 and 512 px; no figure of the look, which does not exist yet | 40 … 150 |
| 22 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthLook --skip TimeLockLabyrinthLookPinTests` | all pass; `PROBE tl-look-digest <hex>`, `PROBE codes 200 1056648 0`, `PROBE reversible 129675 0 naive=7468` | 25 … 150 |
| 23 | `host-look-a2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthLook --skip TimeLockLabyrinthLookPinTests` | the same digest (RECORD rule) | 25 … 150 |
| 24 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthLookPinTests` | pinned digest equal (compared in debug only) | 15 … 60 |
| 25 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests` | scene, look, probe and pin suites pass | 110 … 220 |
| 26 | `tl-scene-pins` | `python3 scripts/compare_line_range.py <t001 commit> Packages/ExperiencesRound03/TimeLockLabyrinth/SceneTests/TimeLockLabyrinthSceneTests.swift 52 56` | exit 0 (five scene digests) | < 1 |
| 27 | `scene-sources-unchanged` | `git diff --exit-code --stat <t001 commit> -- Packages/ExperiencesRound03/TimeLockLabyrinth/Core Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthScene.swift Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/TimeLockLabyrinthSceneCompiler.swift Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthGeometryDrawing.swift docs/apps/time-lock-labyrinth/stills` | exit 0 | < 1 |
| 28 | `tl-no-shared-copy` | `git grep --no-index -L -F -e "base + SIMD3<Double>(repeating:" -e "lit + SIMD3<Double>(repeating:" -e "1e-5" -e ghostFade -e "cos(" -- Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift` | file listed: no lamp sum, inline division, ghost fade or own rotation | < 1 |
| 29 | `tl-no-blend-copy` | `git grep --no-index -L -F -w -e ease -- Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthPartCodes.swift Packages/ExperiencesRound03/TimeLockLabyrinth/Scene/LabyrinthShading.swift` | both files listed; the word must not appear in a comment either | < 1 |
| 30 | `tl-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int\|mat2) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/TimeLockLabyrinth/Experience/TimeLockLabyrinthShaders.swift` | file listed | < 1 |
| 31 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds; `-r2` continues a timed-out build | 200 … 540 |
| 32 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthSceneTests/TimeLockLabyrinthLookTests TimeLockLabyrinthSceneTests/TimeLockLabyrinthLookPinTests TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLookParityTests --result-name r03g2005-look-27-x` | 27 grids and the composites ≤ 2/255, motion ≤ 0.5 px, digest equal to the host's, `PROBE uniform-vectors` ≤ 32 | 100 … 500 |
| 33 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitSafetyTests TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2005-safety-27-x` (no write switch) | flashes ≤ 3 with a largest region change ≥ 0.1 in both step series, their controls without a rest printed (4 predicted), Reduce Motion and Flashing, fallback, lifecycle, 0 leaks, fingerprint unchanged; flat stills pass | 60 … 300 |
| 34 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthLitStillTests --result-name r03g2005-stills-27-x` (write switch) | 5 PNGs at 256 px; `lit-order` on the five and on the drawn checks (R6), `glow-band` ≥ 0.02 at 1,024 px on all five levels, the 512-px gain printed only (P1); step frames byte-equal in both directions | 60 … 300 |
| 35 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/time-lock-labyrinth/stills-lit/ios27 --b docs/apps/time-lock-labyrinth/stills-lit/ios27 --ids tl-001 tl-021 tl-041 tl-061 tl-081 --limit 0` | 5 stills, maxdiff 0/255 | < 1 |
| 36 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/time-lock-labyrinth/stills-lit/ios27 --b docs/apps/time-lock-labyrinth/stills-lit/ios27 --limit 0` | `SHA256SUMS: ok (5 stills)` | < 1 |
| 37 | `vc-glsl-untouched` | `git diff --exit-code --stat <lift commit> -- Packages/VisualCoreRendering/Sources` | exit 0; re-based and named when another gate's lift lands in between | < 1 |
| 38 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2005-tl-api.txt --update` | at most 517 (292 and 230, predicted; P5, A7); 0 undocumented | 0.1 |
| 39 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files nor in the three forwarded files of Pendulum Timeglass; both games' build folders are removed first (P10) | 10 … 120 |
| 40 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests.probeCompileTimeOfTheLargestLevel` | compile time printed, and the Release build of the new files | 100 … 200 |
| 41 | `ci-mirror-e` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglass\|TimeLockLabyrinth` (alone) | ≤ 432 s; to 459 s a warning in the record | 300 … 400 |
| 42 | `readme-lift` | `git grep -n -F -e GhostTrail -e vc_ghostWeight -- Packages/VisualCore/README.md Packages/VisualCoreRendering/README.md` | both files listed; runs with the lift | < 1 |
| 43 | `docs` | `python3 scripts/validate_docs.py` | exit 0; planned repeat `docs-r2` | 2 |
| 44 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0; rows 44 … 46 may be cited from the last sibling gate when `scripts` and `Tools` did not change since (P12, T-046) | 45 … 260 |
| 45 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 | 20 … 40 |
| 46 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 | 320 … 380 |
| 47 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 48 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded, or the read deferred and stated so | < 5 |
| 49 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | 1 |

**RECORD rule.** Rows 22 and 23 print the look digest with the pin holding the text `RECORD`; the lead pins the value
only when both exits are 0 and both digests agree, then runs row 24. The model predicts `87c5d40e…36e64`; any other
value is a finding to explain, never silently pinned. The comparison stands in `#if DEBUG`. Lit PNG digests are printed
and stored in `SHA256SUMS`, not asserted. A failed check is repeated as `-r2` after the fix and both stay on record.

## CI timing

CI group e is `PendulumTimeglass|TimeLockLabyrinth` and its local mirror took 290 s today. R03-G19-05's new host suites
and this gate's (≤ 30 s each planned) bring it to about 350 s [E]. Rule: ≤ 432 s fine; 432 … 459 s a warning in the
record; above 459 s Time-Lock Labyrinth moves to the next free letter, read in ci.yml at T-044 (h is Aurora Geode's,
P8), with a dated comment there, and both groups are measured again. No test is shortened. Host suites compute each
sweep once per process in a static fixture.

## Order of work

1. **T-001**, between two lift windows: rows 1 … 5; `<t001 commit>` is fixed for rows 1, 26 and 27.
2. **At once, without any record** (P6): the manifest for the scene targets, row 20, and the probe, row 21 (lead); every
   draft in scratch copies: A the lift, the forwarding patch and the three simulator suites, B, C and D from the
   contracts. R03-G20-04's own open checks run first, because manifest and probe touch the game's folder.
3. **Lift window, only after R03-G19-05 is recorded** and while no other gate builds VisualCore. Two commits (P13): the
   lift with source, tests, include entry, baseline and READMEs, rows 6 … 11 and 42; then the forwarding, rows 18 and
   19. Neither is pushed yet.
4. **One export of the forwarding commit**: rows 14 … 17. On one differing pixel the GLSL half is reverted by a new
   commit, `vc/ghosttrail.glsl` stays shared (P3) and the four rows run again. Then the pre-push scan and the push of
   both commits; then the reference regression, rows 12 and 13. The window closes.
5. **Held share** (P2): this look is committed before Phase Garden's; T-034 reads the state once.
6. **Scene install, only after R03-G20-04 is recorded** (P6): B, then C; row 20 again, rows 22, 23, pin, 24 … 29.
   Commit. **Experience install**: Package.swift for the experience targets, D, then A's suites; rows 30, 38; commit;
   export; row 31; push; rows 32 … 36. Commit the stills.
7. **Quality**: rows 37, 39, 40, then 41 alone.
8. **Docs**: README row R03-G20, `docs/automatedtesting.md`, contracts reconciled with the code; row 43.
9. Script tests alone, one after the other (44 … 46); 47; 48.
10. Converge until nothing is appended; row 49 last; seal and record; push.

## Parallel work

| Agent | Files | Needs | Delivers |
|---|---|---|---|
| A | lift, its tests, the forwarding patch; then the parity, still and safety suites | contracts, R03-G19-05's files | the lift first, then three suites |
| B | look, part codes, twin | contracts, scene sources | three files that compile against HEAD plus the lift |
| C | host look tests with the pin suite | contracts | the suites of §Tests by name |
| D | shaders and lit drawing | contracts, the sibling's two files as pattern | two files |

One writer per file; agents never build heavily, commit or tick. The lead owns every shared file, retests each result
and keeps the working tree still while a chain runs.

## Tests by name

**Test system (P9).** `GhostTrailParityTests` is XCTest like its neighbours. The three lit suites are Swift Testing,
`@Suite(.serialized) @MainActor` like `TimeLockLabyrinthStillTests`; their names have no `test` prefix, so XCTest would
run none of them. The digest has one literal, in the pin suite, which row 32 runs on iOS too; `digestEqualsTheHost`
prints the digest and checks its form only.

**Paths without a test of their own (P4).** `tiersEqualDetailRows`: the governor's levels. `varietyRangesHold`: an
unknown palette name, a missing entry. `cappedClassesKeepTheirCaps`: the backdrop's limit.
`sharedTermsAreTheSharedTerms`: the zero-length normal, the weight's range. `statesEqualTheRules`: `r03-g20-cx-after`,
`r03-g20-cx-swap`, two snapshots that disagree. `badCodesKeepThePartDark`: `sceneReason`.
`reduceMotionHoldsTheBeatAndCuts`: a given length of 1 … 15. `litStillsShowTheLook`: the replayed witnesses.
`r03-g20-cx-hold` takes the path of `-cx-swap` and has none.

`TimeLockLabyrinthLookTests` (host, C): `digestAndLines` (header, constants, 2, 27, 179, 179, 179, 175 fields),
`invalidLooksAreRefused` (≥ 12, each naming its field), `varietyRangesHold` (100 entries, N 16 … 20, beat 218 … 267),
`tiersEqualDetailRows`, `everyCodedVertexDecodes` (200 scenes, 1,056,648 vertices), `everyEchoFindsItsTick` (every tick
of the five still levels and `r03-g20-wide`'s 121), `uncodedPartsStayDark`, `doorsSpanAsCompiled`, `statesEqualTheRules`
(the counts of SC-R03G2005-003 at targets and starts), `goalReadsTheVerdict` (counterexample 2),
`doorsHoldThroughThePassage` (counterexample 1: 209 of 209 closures 0 for p ≤ 0.75), `swappingBodiesMeet`
(counterexample 3, tl-063 at p = 0.5), `stepsAreReversible` (129,675 pairs, 0 mismatches),
`movedVerticesMeetTheNextTick` (every vertex of traveler, sentinels, rail and pointers, 1e-12),
`pointersWrapWithTheLoop`, `cameraIsTheSameAtEveryTick`, `panesAreFarToNear`, `classesKeepTheirOrder` (with R1),
`cappedClassesKeepTheirCaps`, `glowingClassesKeepTheirBand`, `panesShowThePattern` (over the bed a slat ratio ≥ 1.76,
and the traveler behind a pane ≥ 3 times the pane over the bed), `sharedTermsAreTheSharedTerms`,
`filmFollowsTheDrawnHeight`. `TimeLockLabyrinthLookPinTests`: `lookDigestIsPinned`.

`TimeLockLabyrinthLookParityTests` (simulator, A): `everyClassMatchesTheTwin` (27 grids), `panesCompositeLikeTheTwin` (8
backgrounds, one and two deep), `movedVerticesProjectWithinHalfAPixel` (traveler, sentinel, rail, pointers, pane),
`uniformVectorsStayWithinTheLimit`, `everyProgramCompiles`, `digestEqualsTheHost`.

`TimeLockLabyrinthLitStillTests` (A): `litStillsShowTheLook`, `classOrderHoldsInStillsAndDrawnChecks`,
`glowLeavesTheSilhouettes`, `aStepIsByteEqualInBothDirections` (tl-001 step 4 → 5, N 18, frames 9 and 15),
`caughtRunsStayDim` (tl-001 start at tick 4; tl-063 step 4 → 5, frame 9), `brassPaletteDraws` (tl-002 at tick 5).

`TimeLockLabyrinthLitSafetyTests` (A): `oneBeatDoesNotFlash` (the largest region change is above 0, so the beat reached
the drawing), `opposingStepsDoNotFlash` (R2, R3; the series of research D9 with its control and the build count of a
step), `reduceFlashingHalvesTheGlow`, `reduceMotionHoldsTheBeatAndCuts`, `aFailedShaderFallsBack`,
`badCodesKeepThePartDark`, `releaseResizeAndMemoryWarningRedrawTheSameFrame`, `nothingLeaks`,
`drawingLeavesThePlayUnchanged`, `tierThreeHasNoGlow`, `everyTierFitsTheQuota`.

The lift's tests are in [contracts/ghost-trail.md](contracts/ghost-trail.md) §Tests.

## Carry-forward

To **R03-G20-06**:

- After a step, at least 6 resting frames before a step in the opposite direction (R3), so opposite steps start at least
  22 frames apart. A scrub that wants to be faster cuts instead.
- At least 10 frames between two cuts, whatever causes them: Reduce Motion, a longer jump or a change of the patterns
  (the rule of R03-G19-05 for R03-G19-06).
- The frame index advances at most 60 times a second, because every flash count takes 60 frames as one second (research
  D9).
- The presenter declares `qualityTiers` from the look table; the traveler, cursor and dial pointers are the moving parts
  that picking must follow during a step.

To **X-R03-G20**: every iOS 26.5 run (parity, digest, `stills-lit/ios26`, comparison within 2/255), the shader pins, the
package manifest and the app follow-through. To **R03-G21-05**: the third caller of `GhostTrail`; the held share as the
next lift candidate (research D0).

## Rulings (lead, 2026-12-26: R1 … R7 accepted as recommended)

The checklist step wrote R1 … R4, R6 and R7 into the spec (F1 … F5 in checklists/look.md). O3 is passed to R03-G19-06:
its opposite steps are counted the same way before a pace is chosen. The effect quota at a view that still draws lit is
reached only with a heavier graph (R03-G19-05, measured 2026-12-26), so `everyTierFitsTheQuota` stays an arithmetic
test.


- **R1 — cap of the closed sector.** The spec's cap(metal · closedShade · use, 0.25) lets a front face reach the open
  sector's cap: ratio 1.00, 0.92 in use, 0.81 at the pulse's trough, against its own "at least 1.13 at every normal".
  **Recommend** cap(…, 0.25 · closedShade): 1.13, 1.19, and at least 1.026 at the trough. The digest does not change.
- **R2 — flash scene.** tl-094's ticks 1 and 2 change no region by more than 0.0457 (predicted), so SC-R03G2005-006's
  "at least 0.1" would fail. **Recommend** tl-015's target, ticks 2 and 3, at N = 16 (0.4654 predicted), and tl-019's
  ticks 1 and 2 (0.4566) for R3.
- **R3 — flashes between opposite steps.** The spec's bound of 2 counts doors only. Traveler and present echo add
  swings: without a rest, 120 of the 1,365 target steps reach 4 flashes in a 60-frame window; with 2, 4, 6 and 8 resting
  frames it is 57, 2, 0 and 0 steps (predicted). **Recommend** at least 6 resting frames between opposite steps: the
  safety test runs that series over 180 frames on tl-015 (R2) and on tl-019's ticks 1 and 2, and R03-G20-06 keeps the
  rule. Rejected: a longer step (digest and pace change), a lower glow (the swing is the traveler itself).
- **R4 — pointers are shifted, not turned.** Spec Q2 turns each pointer about its dial's axis. SC-R03G2005-004 asks only
  for centres at p = 1, and those land within 3.6e-16; the vertices of a turned sphere miss the next tick's mesh by up
  to 0.1000 (loop 2), a pop at the switch. **Recommend** the shift by the turned centre (same path, every vertex within
  4.9e-16) and "every moved vertex" in SC-004. No turn helper is lifted, although R03-G19-05 (O5) expected one here: the
  CPU uses `Mat3.rotation`, and no GLSL rotation remains. Pendulum's inline turn stays as it is.
- **R5 — encoding order.** The spec's sentence puts the light in two places and leaves open whether stops and backdrops
  interleave. **Recommend** the siblings' order: tier, light, numbers, all stops, all backdrops, glow (`87c5d40e…`).
- **R6 — order evidence.** The five stills hold no unwalked tile, dim goal or contact. **Recommend** measuring
  `lit-order` also on tl-001's start at tick 4 and tl-063's step 4 → 5 at frame 9, both already drawn by clarification
  8.
- **R7 — text amendments without a change of values.** Half presence is 0.4409 … 0.5755 once the trail pulse at past 0.5
  is included (the spec's 0.4552 leaves it out); rails over all three stops are 0.0454 … 0.0821 (the spec gives stop 2
  only); the pane ranges hold over the film shares of all tiers; the pane's normal and the slot direction are those of
  contracts/shaders.md; uniform vectors reach 20, not 19. **Recommend** writing them into the spec at the checklist
  step.

Points to settle later, not rulings:

- **O1 — install order.** R03-G19-05's record is open. Drafts, manifest and probe may start; the lift may not.
- **O2 — documented declarations.** 292 today and 230 new; the tool counts equal lines once, so at most 517
  are predicted (P5, A7).
- **O3 — the same rest rule for Pendulum Timeglass.** Its opposite steps may show the same effect; not examined here.

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| A moving vertex stage | reversible motion without rebuilding meshes | a CPU rebuild costs buffers per frame and breaks the cache rule |
| A third simulator suite | the write switch must not reach the safety tests | one suite would near 540 s and mix writers |
