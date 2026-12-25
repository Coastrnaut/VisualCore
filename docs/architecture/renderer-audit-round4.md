# Renderer audit for Round 4 (R04-F02)

**Date**: 2026-12-24 · **Gate**: R04-F02 · **Prior completions re-audited**: R03-F02
([audit](renderer-audit-round3.md), [spec](../../specs/r03-f02-gl-es-angle-compatibility-and-rende/spec.md)) and R02-F02
([feature 202](../../specs/202-visualcore-public-api-compatibility-and-renderer-capability-probing/spec.md)) ·
**Specification**: [R04-F02](../../specs/r04-f02-gl-es-angle-compatibility-and-rende/spec.md)

**Verdict: no gap.** Every Round 4 requirement is offered by the existing OpenGL ES → ANGLE → Metal renderer on both
simulator runtimes, and every probe frame drew as required. No framework code changed; the public API baseline is
unchanged (run-check `R04-F02.public-api`). Simulator values are not device values: the same check and probes run on
D1, D2 and D3 in the device campaign after ImplementationLock-100.

## Pins

Checked by `python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round4.json` (run-check
`R04-F02.pins`: 0 differences).

| Item | Value |
|---|---|
| ANGLE commit (`External/projectm-ios/Build/ANGLEFrameworks/ANGLE.json`) | `29d18232e8031430f1257b7509ceca20d195114d` |
| ProjectM reference submodule `External/projectm-ios` | `d93edd178525444f86ed8b9f1e70aee7412871b2` |
| Xcode | 27.3 (build 27C47) |
| iOS 27.2 simulator runtime | 24B8117 |
| iOS 26.5 simulator runtime | 23F77 |

**Round 3 Xcode difference.** The Round 3 record (`renderer-pins-round3.json`) names Xcode 27.2 (27B52); on this
machine its check reports `DIFF xcode.version: recorded 27.2, found 27.3` and `DIFF xcode.build: recorded 27B52, found
27C47` and nothing else (run-check `R04-F02.pins-round3`, run with `--expect-diff` for those two items). This is
counterexample 3 of the specification observed for real. The Round 3 record and audit are sealed evidence and stay as
they are; Round 4 names the installed toolchain.

## Requirement table

Source: [renderer-requirements-round4.json](renderer-requirements-round4.json) (schema 1, 48 entries: 32 base entries,
12 glow entries, 1 stencil, 2 instancing and 1 depth texture), derived from the catalog's `family` and `design` fields
for the 25 Round 4 games. No entry needs a fallback.

| Family | Feature | Minimum | Games | iOS 27.2 | iOS 26.5 |
|---|---|---|---|---|---|
| Crystal solids | `depthTarget` | 1 | 7 | passed | passed |
| Crystal solids | `additiveBlend` | 1 | 7 | passed | passed |
| Crystal solids | `fragmentHighp` | 23 | 7 | passed | passed |
| Crystal solids | `textureSize` | 2048 | 7 | passed | passed |
| Crystal solids | `halfFloatTarget` | 1 | 3 | passed | passed |
| Crystal solids | `drawBuffers` | 2 | 3 | passed | passed |
| Crystal solids | `instancedDraw` | 1 | 7 | passed | passed |
| Wave mathematics | `depthTarget` | 1 | 1 | passed | passed |
| Wave mathematics | `additiveBlend` | 1 | 1 | passed | passed |
| Wave mathematics | `fragmentHighp` | 23 | 1 | passed | passed |
| Wave mathematics | `textureSize` | 2048 | 1 | passed | passed |
| Wave mathematics | `halfFloatTarget` | 1 | 1 | passed | passed |
| Wave mathematics | `drawBuffers` | 2 | 1 | passed | passed |
| Temporal puzzles | `depthTarget` | 1 | 5 | passed | passed |
| Temporal puzzles | `additiveBlend` | 1 | 5 | passed | passed |
| Temporal puzzles | `fragmentHighp` | 23 | 5 | passed | passed |
| Temporal puzzles | `textureSize` | 2048 | 5 | passed | passed |
| Temporal puzzles | `halfFloatTarget` | 1 | 2 | passed | passed |
| Temporal puzzles | `drawBuffers` | 2 | 2 | passed | passed |
| Temporal puzzles | `depthTexture` | 1 | 1 | passed | passed |
| Chromatic logic | `depthTarget` | 1 | 3 | passed | passed |
| Chromatic logic | `additiveBlend` | 1 | 3 | passed | passed |
| Chromatic logic | `fragmentHighp` | 23 | 3 | passed | passed |
| Chromatic logic | `textureSize` | 2048 | 3 | passed | passed |
| Chromatic logic | `halfFloatTarget` | 1 | 3 | passed | passed |
| Chromatic logic | `drawBuffers` | 2 | 3 | passed | passed |
| Shadow construction | `depthTarget` | 1 | 5 | passed | passed |
| Shadow construction | `additiveBlend` | 1 | 5 | passed | passed |
| Shadow construction | `fragmentHighp` | 23 | 5 | passed | passed |
| Shadow construction | `textureSize` | 2048 | 5 | passed | passed |
| Shadow construction | `stencilBits` | 8 | 5 | passed | passed |
| Spatial puzzles | `depthTarget` | 1 | 1 | passed | passed |
| Spatial puzzles | `additiveBlend` | 1 | 1 | passed | passed |
| Spatial puzzles | `fragmentHighp` | 23 | 1 | passed | passed |
| Spatial puzzles | `textureSize` | 2048 | 1 | passed | passed |
| Spatial puzzles | `halfFloatTarget` | 1 | 1 | passed | passed |
| Spatial puzzles | `drawBuffers` | 2 | 1 | passed | passed |
| Wave optics | `depthTarget` | 1 | 2 | passed | passed |
| Wave optics | `additiveBlend` | 1 | 2 | passed | passed |
| Wave optics | `fragmentHighp` | 23 | 2 | passed | passed |
| Wave optics | `textureSize` | 2048 | 2 | passed | passed |
| Acoustic geometry | `depthTarget` | 1 | 1 | passed | passed |
| Acoustic geometry | `additiveBlend` | 1 | 1 | passed | passed |
| Acoustic geometry | `fragmentHighp` | 23 | 1 | passed | passed |
| Acoustic geometry | `textureSize` | 2048 | 1 | passed | passed |
| Acoustic geometry | `halfFloatTarget` | 1 | 1 | passed | passed |
| Acoustic geometry | `drawBuffers` | 2 | 1 | passed | passed |
| Acoustic geometry | `instancedDraw` | 1 | 1 | passed | passed |

Results from `Round4RendererAuditTests.testEveryTableEntryIsAnsweredOnAFreshHost` (run-checks `R04-F02.audit-27`,
18.2 s, and `R04-F02.audit-26`, 23.5 s, each with `Round3RendererAuditTests` in the same run): 48 of 48 entries passed
on each runtime, none failed or unanswered. 16 tests passed per runtime (9 Round 4, 7 Round 3 unchanged). The table
decoder refuses the invalid tables before any render host exists (unknown schema, family or feature, a negative
minimum, a duplicate, a foreign or Round 3 game, a game under the wrong family, a fallback on a passing entry); a
stencil reader reporting 0 bits gives an unavailable probe with no frame and no `PROBE` line
(`testAStencilReaderReportingZeroIsUnavailableAndWritesNoFrame`).

## Probe frames

Each frame is 64 × 64, drawn by code (no image asset), attached to the test result and logged with the SHA-256 of its
bytes. 32 frames per runtime: `depth` and `additive` for each of the 8 families, `halfFloat` and `twoDrawBuffers`
for the 6 families with a glow game, `stencil` for Shadow construction, `instancing` for Crystal solids and Acoustic
geometry, and `depthTexture` for Temporal puzzles. Stencil: the masked rectangle takes the draw colour, the outside
keeps the clear colour, and the depth-stencil attachment reports at least 8 stencil bits. Instancing: four instances
with divisor 1 land in four quadrants and the centre keeps the clear colour. Depth texture: a second pass sampling a
`GL_DEPTH_COMPONENT24` texture reads the nearer depth (red byte 64 ± 2). The probes use raw GL calls through
`CVisualCoreGL` in the test. Hashes are per runtime and are not compared across runtimes. The lines below are the Round
4 test's lines copied from the logs (the Round 3 test's 14 lines of the same run are not repeated).

### iOS 27.2

```text
PROBE acoustic-geometry 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE acoustic-geometry 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE acoustic-geometry 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE acoustic-geometry 27.2 64x64 instancing sha256=8439ead895a48b3bedd27ab31c65d5172d544764b022806739f98afc8b842056
PROBE acoustic-geometry 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE chromatic-logic 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE chromatic-logic 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE chromatic-logic 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE chromatic-logic 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE crystal-solids 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE crystal-solids 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE crystal-solids 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE crystal-solids 27.2 64x64 instancing sha256=8439ead895a48b3bedd27ab31c65d5172d544764b022806739f98afc8b842056
PROBE crystal-solids 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE shadow-construction 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE shadow-construction 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE shadow-construction 27.2 64x64 stencil sha256=25217c18ad1abc53411fe900b4d872cfce19f4c45d35e492927b80fd27682b87
PROBE spatial-puzzles 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE spatial-puzzles 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE spatial-puzzles 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE spatial-puzzles 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE temporal-puzzles 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE temporal-puzzles 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE temporal-puzzles 27.2 64x64 depthTexture sha256=bfda3fd645562b307184d21b1d9a41ff7a4f9ae606d3d585e87044e06791d525
PROBE temporal-puzzles 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE temporal-puzzles 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE wave-mathematics 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE wave-mathematics 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE wave-mathematics 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE wave-mathematics 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE wave-optics 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE wave-optics 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
```

### iOS 26.5

```text
PROBE acoustic-geometry 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE acoustic-geometry 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE acoustic-geometry 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE acoustic-geometry 26.5 64x64 instancing sha256=8439ead895a48b3bedd27ab31c65d5172d544764b022806739f98afc8b842056
PROBE acoustic-geometry 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE chromatic-logic 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE chromatic-logic 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE chromatic-logic 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE chromatic-logic 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE crystal-solids 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE crystal-solids 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE crystal-solids 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE crystal-solids 26.5 64x64 instancing sha256=8439ead895a48b3bedd27ab31c65d5172d544764b022806739f98afc8b842056
PROBE crystal-solids 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE shadow-construction 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE shadow-construction 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE shadow-construction 26.5 64x64 stencil sha256=25217c18ad1abc53411fe900b4d872cfce19f4c45d35e492927b80fd27682b87
PROBE spatial-puzzles 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE spatial-puzzles 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE spatial-puzzles 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE spatial-puzzles 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE temporal-puzzles 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE temporal-puzzles 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE temporal-puzzles 26.5 64x64 depthTexture sha256=bfda3fd645562b307184d21b1d9a41ff7a4f9ae606d3d585e87044e06791d525
PROBE temporal-puzzles 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE temporal-puzzles 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE wave-mathematics 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE wave-mathematics 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE wave-mathematics 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE wave-mathematics 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE wave-optics 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE wave-optics 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
```

## Framework findings

No framework render target carries a stencil buffer or is a depth texture. Both features are offered by the renderer
(the probes above draw them), so this is a framework finding, not a gap. It is closed by a named fallback: the game
feature that first draws it (the Shadow construction renderer for the stencil, R04-G07's renderer for the depth texture)
adds the additive framework change with its own tests and API baseline update. Instancing is already offered by the
framework's `InstancedMeshRenderer`.

## Shader library

The full VisualCoreRendering package tests pass on both runtimes (run-checks `R04-F02.rendering-27` and
`R04-F02.rendering-26`): 7 test bundles on each runtime, 0 failures. `VisualCoreRenderingTests` ran 315 tests, of which
33 are the shader compile and shader-family tests (`ShaderValidationTests` 2, `ShaderProgramTests` 6,
`ShaderBundleTests` 2, `ShaderBindingTests` 5, `ShaderMeshRendererTests` 4, `SDFShaderParityTests` 3,
`SkyShaderTests` 2, `SpectralShaderTests` 3, `ClueShaderTests` 2, `FullScreenShaderSceneTests` 4) that compile and
link the GLSL ES 3.00 library the Round 4 games start from. The other bundles ran: VisualCoreUITests 109,
VisualCoreAudioTests 84, VisualCoreEffectsTests 42, VisualCoreStoreTests 15, VisualCoreAutomationTests 15 and
VisualCoreExperienceHostTests 195 (775 tests in all per runtime).

## Evidence

Run-checks of gate R04-F02: `pins`, `pins-round3`, `pins-tests`, `public-api`, `audit-27`, `audit-26`, `rendering-27`,
`rendering-26`, `reference-1`, `reference-2`, `script-tests-a`, `script-tests-b`, `script-tests-c`, `docs`,
`audit-doc`. This document is checked against the pin record and 32 probe lines per runtime by
`check_renderer_pins.py --audit --probes-per-runtime 32`.
