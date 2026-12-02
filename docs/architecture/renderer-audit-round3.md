# Renderer audit for Round 3 (R03-F02)

**Date**: 2026-12-01 · **Gate**: R03-F02 · **Prior completion re-audited**: R02-F02
([feature 202](../../specs/202-visualcore-public-api-compatibility-and-renderer-capability-probing/spec.md)) ·
**Specification**: [R03-F02](../../specs/r03-f02-gl-es-angle-compatibility-and-rende/spec.md)

**Verdict: no gap.** Every Round 3 requirement is offered by the existing OpenGL ES → ANGLE → Metal renderer on both
simulator runtimes, and every probe frame drew as required. No framework code changed; the public API baseline is
unchanged. Simulator values are not device values: the same check and probes run on D1, D2 and D3 in the device
campaign after ImplementationLock-100.

## Pins

Checked by `python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round3.json` (run-check
`R03-F02.pins`: 0 differences).

| Item | Value |
|---|---|
| ANGLE commit (`External/projectm-ios/Build/ANGLEFrameworks/ANGLE.json`) | `29d18232e8031430f1257b7509ceca20d195114d` (Metal backend only, deployment target 26.0) |
| ProjectM reference submodule `External/projectm-ios` | `d93edd178525444f86ed8b9f1e70aee7412871b2` |
| Xcode | 27.2 (build 27B52) |
| iOS 27.2 simulator runtime | 24B8117 |
| iOS 26.5 simulator runtime | 23F77 |

## Requirement table

Source: [renderer-requirements-round3.json](renderer-requirements-round3.json) (schema 1, 22 entries), derived from the
catalog's `family` and `design` fields. Families: Wave mathematics (12 games), Chromatic logic (7), Temporal puzzles
(3), Crystal solids (3). The 20 games whose design names emission, glow or bloom also need a half-float target and two
draw buffers.

| Family | Feature | Minimum | Games | iOS 27.2 | iOS 26.5 |
|---|---|---|---|---|---|
| Wave mathematics | `depthTarget` | 1 | 12 | passed | passed |
| Wave mathematics | `additiveBlend` | 1 | 12 | passed | passed |
| Wave mathematics | `fragmentHighp` | 23 | 12 | passed | passed |
| Wave mathematics | `textureSize` | 2048 | 12 | passed | passed |
| Wave mathematics | `halfFloatTarget` | 1 | 12 | passed | passed |
| Wave mathematics | `drawBuffers` | 2 | 12 | passed | passed |
| Chromatic logic | `depthTarget` | 1 | 7 | passed | passed |
| Chromatic logic | `additiveBlend` | 1 | 7 | passed | passed |
| Chromatic logic | `fragmentHighp` | 23 | 7 | passed | passed |
| Chromatic logic | `textureSize` | 2048 | 7 | passed | passed |
| Chromatic logic | `halfFloatTarget` | 1 | 7 | passed | passed |
| Chromatic logic | `drawBuffers` | 2 | 7 | passed | passed |
| Temporal puzzles | `depthTarget` | 1 | 3 | passed | passed |
| Temporal puzzles | `additiveBlend` | 1 | 3 | passed | passed |
| Temporal puzzles | `fragmentHighp` | 23 | 3 | passed | passed |
| Temporal puzzles | `textureSize` | 2048 | 3 | passed | passed |
| Temporal puzzles | `halfFloatTarget` | 1 | 1 | passed | passed |
| Temporal puzzles | `drawBuffers` | 2 | 1 | passed | passed |
| Crystal solids | `depthTarget` | 1 | 3 | passed | passed |
| Crystal solids | `additiveBlend` | 1 | 3 | passed | passed |
| Crystal solids | `fragmentHighp` | 23 | 3 | passed | passed |
| Crystal solids | `textureSize` | 2048 | 3 | passed | passed |

Results from `Round3RendererAuditTests.testEveryTableEntryIsAnsweredOnAFreshHost` (run-checks `R03-F02.audit-27` and
`R03-F02.audit-26`): 22 of 22 entries passed on each runtime, none failed or unanswered. The table decoder refuses 7
invalid tables before any render host exists; a report without the half-float extension gives an unavailable probe and
no frame.

## Probe frames

Each frame is 64 × 64, drawn by code (no image asset), attached to the test result in the run's result bundle and
logged with the SHA-256 of its bytes. Depth: the near quad drawn first stays in front of the far quad drawn later.
Additive: the overlap is at least 20/255 brighter than each input. Half-float: a written 2.0 reads back above 1.5.
Two draw buffers: one draw fills both colour attachments with their own colours. Hashes are per runtime and are not
compared across runtimes.

### iOS 27.2

```text
PROBE chromatic-logic 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE chromatic-logic 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE chromatic-logic 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE chromatic-logic 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE crystal-solids 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE crystal-solids 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE temporal-puzzles 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE temporal-puzzles 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE temporal-puzzles 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE temporal-puzzles 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE wave-mathematics 27.2 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE wave-mathematics 27.2 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE wave-mathematics 27.2 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE wave-mathematics 27.2 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
```

### iOS 26.5

```text
PROBE chromatic-logic 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE chromatic-logic 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE chromatic-logic 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE chromatic-logic 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE crystal-solids 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE crystal-solids 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE temporal-puzzles 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE temporal-puzzles 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE temporal-puzzles 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE temporal-puzzles 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
PROBE wave-mathematics 26.5 64x64 additive sha256=34e7756113602bf7f98d50898304200636e3fe87eede2ab0adff6d3b9796b864
PROBE wave-mathematics 26.5 64x64 depth sha256=3d558540e8c59a9e6915aaa700c8d714c8927167920bf0bcf84c4ece2589f368
PROBE wave-mathematics 26.5 64x64 halfFloat sha256=c8d93aec173710b5b4764e50cf83f332aa68cf823ad2d257ec7cb0bd114ed081
PROBE wave-mathematics 26.5 64x64 twoDrawBuffers sha256=5198fc5d5b16cf4ba02acd2c8478341e5a02ac54b071e3f3c9fc74a09cd48358
```

## Shader library

The full VisualCoreRendering package tests pass on both runtimes (run-checks `R03-F02.rendering-27` and
`R03-F02.rendering-26`): 603 tests in 7 test bundles on each runtime, 0 failures; `VisualCoreRenderingTests` ran 251,
of which 33 are the shader compile and shader-family tests (`ShaderValidationTests`, `ShaderProgramTests`,
`ShaderBundleTests`, `ShaderBindingTests`, `ShaderHashParityTests`, `ShaderMeshRendererTests`, `SDFShaderParityTests`,
`SkyShaderTests`, `SpectralShaderTests`, `ClueShaderTests`, `FullScreenShaderSceneTests`) that compile and link the
GLSL ES 3.00 library the Round 3 games start from.

## Evidence

Run-checks of gate R03-F02: `baseline-rendering-27`, `baseline-public-api`, `pins`, `pins-tests`, `audit-27`,
`audit-26`, `rendering-27`, `rendering-26`, `public-api`, `reference-1`, `reference-2`, `audit-doc`. This document is
checked against the pin record and the expected probe lines by `check_renderer_pins.py --audit`.
