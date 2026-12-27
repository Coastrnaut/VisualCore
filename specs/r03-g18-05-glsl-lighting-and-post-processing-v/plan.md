# Implementation Plan: R03-G18-05 — Wavefront Weaver: GLSL lighting and post-processing visual signature

**Branch**: `r03-g18-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-26 | **Spec**: [spec.md](spec.md) (clarified 2026-12-26, amended A1 … A8 at the checklist step)

The analyze step of 2026-12-26 corrected rows 4 and 26, added row 35 and changed the texts marked "analyze A<n>"; the
list with its reasons is at the end of [tasks.md](tasks.md). No look value and no digest changed.

Number tags: [M] model, [R] read from source, [C] measured before with its check name, [E] estimate.

## Summary

Wavefront Weaver gets its lit look on the shared OpenGL ES → ANGLE → Metal path: clear translucent wave shells coloured
cell by cell by the interference value, pearl node beads, target rings that ignite when the contour is woven, coloured
oscillator rings whose bright spot shows the phase, five water palettes, the shared safe glow and four quality tiers.

- **Shared code**: none added. Translucent classes and `farToNear` are adopted from R03-G17-05 (branch B).
- **`WavefrontWeaverScene`** (pure): look table, part codes, state uniforms, CPU twin.
- **`WavefrontWeaverExperience`** (iOS): six GLSL programs and the lit drawing with its flat fallback.
- **Model**: prediction digest `c050673b…97ba5`, look digest `c5a4dbef…74c4` ([research.md](research.md)).

## Technical Context

- **Language**: Swift 6, strict concurrency; GLSL ES 3.00 through the shared include expansion.
- **Deployment**: iOS 26.0, macOS 15.0 host. Simulator evidence on `sim-27.2`; `sim-26.5` at X-R03-G18.
- **Dependencies** (`Packages/ExperiencesRound03/Package.swift`, lead only, two steps [R]): step 1 with the probe,
  `WavefrontWeaverScene` (:298) and its tests (:305) gain VisualCoreShaderSource, VisualCoreEffectsGraph,
  VisualCoreParameters and VisualCoreDiagnostics, the tests also VisualCoreTestSupport; step 2 with the iOS files,
  `WavefrontWeaverExperience` (:312) and its tests (:319) gain the same four products and VisualCoreEffects (iOS only),
  the tests alone also VisualCoreTestSupport for `FlashCounter` (analyze A13).
- **App shape**: no new target, scheme, bundle identifier, store listing or `project.yml` change.
- **Storage**: none. Stills are written only when `TEST_RUNNER_VC_WRITE_STILLS` is set in the shell.
- **Performance**: twin and states O(cells + parts) per snapshot; new host tests at most 30 s; GPU cost is a device
  question.
- **Memory**: at 1,290 × 2,796 px about 57 MB of targets (spec), coded copies at most 210,816 bytes; released on a
  memory warning.
- **Devices**: none before ImplementationLock-100 (`migration_ledger.py guard-device`). D3 is never updated from
  iPadOS 26.5.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: `LitPartDrawing` and `EffectScene`; no second renderer; `Vendor/angle` and `External/projectm-ios` untouched |
| II App-neutral public API | pass: no shared declaration added; game types stay in ExperiencesRound03 |
| II-a Preserve the reference | pass: no shared source changes, so no regression run is due (row 5 proves it) |
| III GPU lifecycle and threads | pass: main actor; `LitDrawingLifecycle` releases and rebuilds |
| IV Host-testable, test-first | pass: look, codes, states and twin are pure |
| V Implementation before devices | pass: simulator only |
| VI Evidence over assertion | pass: figures tagged; two pinned values reproduced before predicting; simulator results named as such |
| VII Accessible UI | pass: Reduce Motion, Reduce Flashing, flash count; states differ in shape and brightness; audits wait for devices |
| VIII Public Apple APIs, privacy | pass: no network, tracking or private API |
| IX Bounded untrusted input | pass: look, variety and codes checked before any GL call; at most 64 cells, 4 sources, 6 radii |
| X Licensing and provenance | pass: shaders and look written in code; no asset |
| XI One app | pass: existing targets of experience R03-G18; no new target, bundle identifier or listing |
| XII One purchase, no advertising | pass: no store or advertising code |
| XIII Code-driven visuals | pass: GLSL and procedural meshes; every shared piece reused (table below) |

After design: unchanged. No shader or drawing changes the play state (fingerprint asserted).

## Project Structure

`WW` = `Packages/ExperiencesRound03/WavefrontWeaver`. One owner per file.

| File | State | Owner |
|---|---|---|
| `WW/Scene/WavefrontWeaverLook.swift`, `WW/Scene/WeavePartCodes.swift`, `WW/Scene/WeaveShading.swift` | new | A |
| `WW/SceneTests/WavefrontWeaverLookTests.swift` | new | B |
| `WW/SceneTests/WavefrontWeaverLookProbeTests.swift` | new | lead |
| `WW/Experience/WavefrontWeaverShaders.swift`, `WW/Experience/WavefrontWeaverLitDrawing.swift` | new | C |
| `WW/ExperienceTests/WavefrontWeaverLookParityTests.swift` (parity, composite, uniforms) | new | D |
| `WW/ExperienceTests/WavefrontWeaverLitSafetyTests.swift` (flash, motion, fallback, lifecycle) | new | D |
| `WW/ExperienceTests/WavefrontWeaverLitStillTests.swift` (order, band, stills) | new | D |
| `Packages/ExperiencesRound03/Package.swift` | edited, two steps | lead |
| `docs/apps/wavefront-weaver/stills-lit/ios27/` (5 PNGs, `SHA256SUMS`) | new | lead |
| `README.md`, `docs/automatedtesting.md`, spec amendments; `.github/workflows/ci.yml` only if row 27 demands it | edited | lead |

The safety suite is a file of its own, so that the write switch stays away from tests that must not write. Unchanged:
`WW/Core`, `WavefrontWeaverScene.swift`, `WavefrontWeaverSceneCompiler.swift`, `WavefrontWeaverGeometryDrawing.swift`,
all of VisualCore and VisualCoreRendering.

## Reuse (file and line at `1769e6c06`)

`VC` = `Packages/VisualCore/Sources`, `VR` = `Packages/VisualCoreRendering/Sources`.

| Piece | Where | Use |
|---|---|---|
| `LitLight`, `base`, `specular`, `luminance`, `capLuminance`, `fitted`, `encode` | VC/VisualCoreShaderSource/LitShading.swift:32, :97, :113, :126, :156, :170, :187 | every class |
| `LitShading.lamp` | VC/VisualCoreShaderSource/LitShading+Lamp.swift:24 | beads, rings, oscillators, hands, warn |
| `GlassShading.tint`, `colour` | VC/VisualCoreShaderSource/GlassShading.swift:55, :65 | shells, ball bodies, warn colour |
| `HueWheel.z12`, `uniforms`, `linear(wrapping:)` | VC/VisualCoreParameters/HueWheel.swift:24, :97, :107 | source hues |
| `TravellingWave.gain`, `reducedBeat` | VC/VisualCoreParameters/TravellingWave.swift:30, :59 | pulse, chase, breathing |
| `RadialGradient`, `color(at:)` | VC/VisualCoreParameters/RadialGradient.swift:39, :76 | backdrops |
| `RadialBackdropFrame` | VR/VisualCoreRendering/RadialBackdropFrame.swift:12 | backdrop frame |
| `VertexCodeRun`, `uncoded`, `coded` | VC/VisualCoreScenes/VertexCode.swift:25, :47, :71 | codes |
| `LatticeLayout.cellCentre` | VC/VisualCoreScenes/LatticeLayout.swift:17 | cell centres |
| `UniformArrayPadding.padded` | VC/VisualCoreShaderSource/UniformArrayPadding.swift:13 | field and marks |
| `LookEncoding`, `LookConstant`, `FieldRangeCheck.firstRefusal` | VC/VisualCoreMath/LookEncoding.swift:14, LookConstant.swift:10, FieldRangeCheck.swift:30 | digest, refusals |
| `GlowSetting` | VC/VisualCoreEffectsGraph/GlowSetting.swift:28 | glow |
| `FrameTimeGovernor` | VC/VisualCoreDiagnostics/FrameTimeGovernor.swift:30 | tier |
| `LitProgramSource`, `LitPart`, `LitPartDrawing` | VR/VisualCoreRendering/LitPartDrawing.swift:41, :79, :104 at `023c1a8fc` | drawing |
| `LitProgramSource.table`, `lookup` | VR/VisualCoreRendering/LitProgramTable.swift:35, :55 | programs |
| `LitProgramUniforms`, `LitPartRenderScene`, `LitDrawingLifecycle`, `CodedPartCache` | VR/VisualCoreRendering/LitProgramUniforms.swift:22, LitPartRenderScene.swift:81, LitDrawingLifecycle.swift:28, CodedPartCache.swift:20 | light, lifecycle, cache |
| `ShaderProgram.setIfPresent(_:vec4Floats:)` | VR/VisualCoreRendering/ShaderProgram.swift:189 | arrays |
| `GlowLitScene`, `EffectScene.glowWrapped` | VR/VisualCoreEffects/GlowLitScene.swift:16, EffectSceneGlow.swift:20 | glow wrapper |
| `StillProbe`, `ParityRun`, `CoverageLayers.glowBand`, `FlashCounter` | VR/VisualCoreRendering/StillProbe.swift:23, ParityRun.swift:57; VC/VisualCoreScenes/CoverageLayers.swift:104; VC/VisualCoreTestSupport/FlashCounter.swift:8 | tests |
| `LitPartDrawing.translucentClasses`, `SphereFraming.farToNear` | R03-G17-05's lift, `023c1a8fc`: VR/VisualCoreRendering/LitPartDrawing.swift:117; VC/VisualCoreScenes/SphereFraming+DrawOrder.swift:21 | shells |

## Architecture

```text
curriculum entry ─ palette, variety ───────────────┐
frame index ─ beat ─────────────────────────┐      │
level, state ─ WavefrontSceneCache ─ snapshot      │
                 │            │             │      │
        WeavePartCodes   WeaveStateUniforms ┤  WeaveLook (tier ← FrameTimeGovernor)
                 │            │             ▼      ▼
          CodedPartCache      └────► WeaveShading (CPU twin; host tests, parity)
                 │
                 └─► WavefrontWeaverLitDrawing (iOS)
                      backdrop → ground → source → shells (translucent, far to near) → marks → nodes
                          │ linear light, fit, sRGB, premultiplied for shells
                          ▼
                      EffectScene.glowWrapped (threshold, blur, add; flash limit)
                          │ failure at any GL step
                          └─► WavefrontWeaverGeometryDrawing (flat, R03-G18-04)
```

Package edges: Experience → Scene → Core; Scene → pure VisualCore products; Experience → VisualCoreRendering and
VisualCoreEffects on iOS. No edge between games.

## Decisions

| # | Decision | Rejected | Research |
|---|---|---|---|
| 1 | Marks and beads after the shells | marks before: the ww-081 ring falls to 0.456 [M] | D5 |
| 2 | Six programs, at most 28 vectors | one program; 48 vectors | D6 |
| 3 | Mark cells from the level (A8) | parsing records text | D2 |
| 4 | Chase position + 1/4 | without it, as first clarified: a quarter turn off | D8 |
| 5 | Pulse position over 6 | over R, which can run inward | D9 |
| 6 | Order and band at 512 px, stills at 256 px | a stronger glow | D10 |
| 7 | Part order for shells, error bounded | per-facet parts | D11 |
| 8 | `blockTint` a named, encoded constant | a literal outside the digest | D7 |

## Fail-closed paths

| Failure | Path |
|---|---|
| look or variety out of range | `r3-g18.look`, first field; before any GL call |
| unknown palette, no entry, bad entry | shallows; neutral variety |
| state, tier or level fingerprint refused | `sceneReason`; previous picture kept |
| codes do not add up (any number of parts) | each such part uncoded, count 0 in its own draw: source all body, shells gain 1; `codeReason` |
| unknown program class, build failure, GL throw | flat fallback, `fallbackReason` |
| glow graph over the quota | the shared renderer passes the scene through and records the error (read from the shared source; this gate tests the refusal on the host, not the pass-through, analyze A12) |

**Lifecycle.** Built on the first frame; resize rebuilds glow targets; context loss and memory warning release GPU
objects and rebuild from the coded copies; teardown leaves 0 objects.

**Isolation.** The Scene module imports no rendering module. The drawing is `@MainActor`, owns its cache and never
writes to a play.

**Numeric stability.** Zero normals pass the shared guard; θ is 0 at the centre; cell indices are clamped; every phase
is reduced before a sine; `highp` in every stage; v is an integer ÷ 8n.

## Tests

- **Host look (B)**: digest and field counts 2, 40, 75, 75, 75, 71; refusals by name, two unreachable ones listed;
  variety sweep over 100 entries; tiers equal detail rows; codes over 200 scenes (326,144 vertices); field, marks, woven
  against the readout; lookup of every curriculum cell and shape sample; caps; monotone shells; chase peak at 30° · φ;
  outward lag 0 … 0.5 for R 2 … 6; shell order for two eyes; uncoded parts never glow; the three counterexamples by name
  (ww-058 start: a fault bead and unwoven rings; ww-081 target: 20 crest-cell readings, 2 nodes; ww-082 after 6 of its 8
  stored moves, analyze A5: cell (2, 3, 0) at v = −1, darkest and clearest); `WavefrontSceneFixtures.cube()` takes hue
  step 1 for its fourth source; a certified copy of `r03-g18-fx-small` at its woven state is judged `impossible` and
  ignites no ring (analyze A7; the cube is physically unwoven too); the five still witnesses replayed reach the state
  uniforms of their stored targets. Digests compared inside `#if DEBUG`.
- **Parity (D)**: 20 grids of 64 × 64 within 2/255; one shell over a known background and two layers in order; counted
  uniform vectors ≤ 32.
- **Safety (D)**: 240 frames of ww-001's target at 128 px, flashes ≤ 3, largest region change printed; Reduce Motion
  byte-equal; Reduce Flashing band ratio 0.3 … 0.7; forced build and code failure; release, recreate, resize; play
  fingerprint; effect quota at 2,048 × 2,732 px.
- **Stills (D)**: class order (visible masks, bed on the frame without shells, analyze A8 and A24) and band at 512 px,
  an ordered class skipped in a scene that holds it fails; every bead, ring and frame pixel equals the frame drawn
  without shells; far backdrop below 5 %; tier 3's band below 0.005; ww-058 and ww-002 starts; tiers 0 … 3 of ww-081;
  five PNGs at 256 px.
- Seams sit in `#if DEBUG || VISUALCORE_AUTOMATION`. Tables are loops, not nested literals. Typed throws use a plain
  `catch`.

## Run-checks

`python3 scripts/migration_ledger.py run-check --gate R03-G18-05 --name <name> --timeout 540 -- <argv>` (script tests
900). `\|` in a cell is `|`. Seconds are [E].

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 1769e6c06 -- Packages/ExperiencesRound03/WavefrontWeaver docs/apps/wavefront-weaver` | exit 0 | < 1 |
| 2 | `model` | `python3 -I -B .autonomy/private/lead-scripts/g1805/run_all.py` | prediction digest `c050673b…97ba5` | 35 |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1805-ww-api-before.txt --update` | 292 | < 1 |
| 4 | `translucent-present` | `git grep -n -F -e "public var translucentClasses: Set<Int>" -e "public static func farToNear(" HEAD -- docs/api/visualcore-public-api.txt` | both lines, committed; read before the tick (one alone also exits 0) | < 1 |
| 5 | `shared-untouched` | `git log --oneline --grep=R03-G18-05 -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | empty output, read before the tick | < 1 |
| 6 | `host-build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds after manifest step 1 | 30 … 180 |
| 7 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverLookProbeTests` | run lengths, `PROBE codes`, `PROBE classes` equal the model | 40 … 150 |
| 8 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverLookTests` | all pass; look digest printed | 25 … 150 |
| 9 | `host-look-a2` | same argv as 8 | the same digest | 25 … 150 |
| 10 | `host-look-pin` | same argv as 8, pin in place | pinned digest equal | 15 … 60 |
| 11 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests` | look, probe and scene suites pass | 70 … 150 |
| 12 | `ww-scene-pins` | `python3 scripts/compare_line_range.py 1769e6c06 Packages/ExperiencesRound03/WavefrontWeaver/SceneTests/WavefrontWeaverSceneTests.swift 251 257` | equal | < 1 |
| 13 | `scene-sources-unchanged` | `git diff --exit-code --stat 1769e6c06 -- Packages/ExperiencesRound03/WavefrontWeaver/Core Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverScene.swift Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverSceneCompiler.swift Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverGeometryDrawing.swift docs/apps/wavefront-weaver/stills` | exit 0 | < 1 |
| 14 | `ww-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverShaders.swift` | file listed | < 1 |
| 15 | `ww-no-own-pass` | `git grep --no-index -L -E -e "vcglBlendFunc\|GL_BLEND\|GL_CULL_FACE\|premultipliedAlpha" -- Packages/ExperiencesRound03/WavefrontWeaver/Experience/WavefrontWeaverLitDrawing.swift` | file listed (comments count too) | < 1 |
| 16 | `ww-no-own-sort` | `git grep --no-index -L -E -e "\.sorted\|\.sort\(" -- Packages/ExperiencesRound03/WavefrontWeaver/Scene/WeavePartCodes.swift` | file listed | < 1 |
| 17 | `sim-build-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | builds; `-r2` continues a timed-out build | 200 … 540 |
| 18 | `sim-27-look-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverSceneTests/WavefrontWeaverLookTests WavefrontWeaverExperienceTests/WavefrontWeaverLookParityTests --result-name r03g1805-look-27-x` | 20 grids and composite ≤ 2/255; digest equal to the host; ≤ 32 vectors | 60 … 240 |
| 19 | `sim-27-safety-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverLitSafetyTests WavefrontWeaverExperienceTests/WavefrontWeaverStillTests --result-name r03g1805-safety-27-x` (no write switch) | flashes ≤ 3; 0 leaks; the flat suite prints its digests, and the five are compared with `docs/apps/wavefront-weaver/stills/ios27/SHA256SUMS` before the tick | 60 … 240 |
| 20 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverLitStillTests --result-name r03g1805-stills-27-x` (write switch in the shell) | 5 PNGs; class order; band ≥ 0.02 at 512 px | 40 … 200 |
| 21 | `stills-copied-27` | `python3 scripts/compare_stills.py --a <export>/docs/apps/wavefront-weaver/stills-lit/ios27 --b docs/apps/wavefront-weaver/stills-lit/ios27 --ids ww-001 ww-021 ww-041 ww-061 ww-081 --limit 0` | maxdiff 0/255 | < 1 |
| 22 | `stills-sums-27` | `python3 scripts/compare_stills.py --a docs/apps/wavefront-weaver/stills-lit/ios27 --b docs/apps/wavefront-weaver/stills-lit/ios27 --limit 0` | `SHA256SUMS: ok (5 stills)` | < 1 |
| 23 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1805-ww-api.txt --update` | 406; 0 undocumented | < 1 |
| 24 | `api` | `python3 scripts/check_public_api.py` | row 35's count plus the lifts named since; this gate adds 0 | < 1 |
| 25 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files | 10 … 120 |
| 26 | `host-release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target WavefrontWeaverScene` | the macOS Release build of the scene target; it does not compile the iOS files | 30 … 200 |
| 27 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver'` (alone; one quoted argument; the filter committed at that moment) | ≤ 459 s; above 432 s a warning | 300 … 450 |
| 28 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 29 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | exit 0 | 45 … 260 |
| 30 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | exit 0 | 20 … 40 |
| 31 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | exit 0 | 320 … 380 |
| 32 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 33 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded, or stated as deferred | < 5 |
| 34 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | 1 |
| 35 | `api-before` | `python3 scripts/check_public_api.py` (runs beside row 4, before any install; numbered last so that no row moves) | N, the shared count before this gate; 0 undocumented | < 1 |

Exit 0 proves nothing by itself in rows 2, 3, 4, 5, 7, 23, 25 and 33: their printed output is read before the tick and
quoted in it (analyze A31).

Row 24 is read-only and fails while another gate's lift is uncommitted; run it between lift windows. With branch B no
row for `host-rendering`, `documented-api`, `cv-*`, `reference-1` or `reference-2` is due here; `sim-26`, `stills-26`
and `stills-compare` belong to X-R03-G18.

**RECORD rule.** The pin holds `RECORD` in rows 8 and 9; it is set only when both exit 0 with one digest. Another value
than the model's is explained first.

## CI group effect

Group c keeps Wavefront Weaver (`PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver`). It
lost Phase Garden and Moire Observatory in `1769e6c06`, and its mirror with the five games took 314.8 s
(`R03-G20-04.ci-mirror-c-r3` [C]; 454.5 s before the move). New test time 5 … 15 s [E]. Above 459 s the heaviest game of
the group moves to the next free letter, h, with both groups measured. No test is shortened.

## Order of work

1. Rows 1 … 4 and 35. The lift is committed (`023c1a8fc`), so row 4 is expected to pass at once.
2. Manifest step 1 with the probe; rows 6, 7.
3. Parallel drafts A, B, C, D from the contracts, in scratch copies.
4. Install A and B; rows 8 … 13, 16; commit and push.
5. Manifest step 2; install C and D; rows 14, 15, 23; commit; refresh the export; row 17; push.
6. Rows 18 … 20 one after the other; copy the stills; rows 21, 22; commit.
7. Rows 5, 24 … 27; README and testing document; rows 28 … 33.
8. Converge until nothing is appended; row 34; seal, record, push.

Agents never build heavily, commit or tick. The working tree stays still while a chain runs. A commit made before its
simulator rows names them as open.

## Risks

| Risk | Handling |
|---|---|
| R03-G17-05's lift changes its contract after its open simulator proof | row 4 gates the install; the drafts need only its two signatures; the export of T-030 holds whatever HEAD holds, and this gate's composite test repeats the proof for its own shells |
| Wrong blend order visible where three sources cross | bounded (D11); ww-084 is looked at once in the still run |
| Mosaic edges on shells look harsh | the truth stays; shellHueShare and shellGlow are the only knobs, through the model |
| Dynamic indexing of `u_field` differs on one runtime | parity grid covers all 64 cells; X gate repeats it on iOS 26.5 |
| GPU last-bit differences | 2/255 limits; digests of PNGs are printed, not asserted |

## Pre-mortem

It is two weeks later and the gate had to be reopened. The still test was green, yet on ww-084 the player could not tell
which rings were lit: the marks had been drawn before the shells after all, because the drawing took the snapshot's part
order instead of `WeaveProgram.drawOrder`, and the test measured only ww-001, where one shell veils little.
**Prevention:** the still test compares every ring, frame and bead pixel of all five still scenes at 512 px, before the
glow, with a frame drawn without shells, byte for byte; at ww-081 the wrong order changes the ring's mean from 0.695 to
0.456 [M], so it cannot pass.

## Open rulings for the lead

Each changed spec text and was applied at the checklist step of 2026-12-26 as the amendment of the same number (A1 … A7;
A8 is decision 3). "The spec's" below means the spec before those amendments. **Ruled 2026-12-26 by the lead under the
owner's standing delegation: R1 … R7 yes, as recommended.**

- **R1 — marks after the shells** (FR-002, US1). Recommend yes (D5). Without it SC-005 fails at ww-081.
- **R2 — `blockTint` as an encoded constant** (Input schema, encoding). Recommend yes; look digest `c5a4dbef…`, else
  `98d7b8da…` (D7).
- **R3 — chase position + 1/4** (FR-005, clarify Q4). Recommend yes; the spec contradicts its own US4 AC2 (D8).
- **R4 — pulse position (i + 0.5) ÷ 6** (clarify Q4). Recommend yes; at R = 3 the spec's runs inward (D9).
- **R5 — order and glow band at 512 px, stills at 256 px** (SC-002, SC-005). Recommend yes (D10).
- **R6 — the bed is exempt from "above the backdrop"** (US1 AC1, SC-002). Recommend yes; mean printed and above 0 (D13).
- **R7 — text corrections**: branch B instead of a lift, iOS 27.2 only here (FR-008, FR-012, SC-001, SC-007, SC-008),
  group c and line numbers, uniform limit 32, a shell shows the cells it cuts (D3). Recommend yes.

## Implementation decisions

- The digest predicted by the model, c5a4dbef…, was measured by `host-look`, pinned, and then
  confirmed by `host-look-a2`: the pin came before the second run, against the RECORD rule. The digests are equal; no
  look value moved.
- Convergence round 1 (2026-12-27) added tests only; the drawing and the shaders stay as they were proved.

## Complexity Tracking

None.
