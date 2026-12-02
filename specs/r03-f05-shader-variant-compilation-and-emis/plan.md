# Implementation Plan: R03-F05 — Shader variant compilation and emissive pass (Round 3)

**Branch**: `r03-f05-shader-variant-compilation-and-emis` (spec directory only; work on `main`) | **Date**: 2026-12-01 |
**Spec**: [spec.md](spec.md)

## Summary

Add one GLSL ES 3.00 library file (`vc/surface.glsl`: rim emission, thin-film iridescence, ghost fade), its pure CPU twin
(`SurfaceShading`), GPU–CPU parity tests on both runtimes and an 8-combination Round 3 surface variant set compiled on
both runtimes; reuse the emissive pass, glow layer, hue and variant machinery; defer MRT. Audit: research.md §0.

## Technical Context

**Language/Version**: Swift 6, GLSL ES 3.00. **Primary Dependencies**: VisualCoreShaderSource, VisualCoreRendering
(test only for GPU). **Storage**: none. **Testing**: host `swift test --package-path Packages/VisualCore --filter
VisualCoreShaderSourceTests`; package tests `VisualCoreRenderingTests/SurfaceShaderParityTests` on iOS 27.2 and 26.5.
**Target Platform**: iOS 26+. **Performance Goals**: each test class < 30 s per runtime. **Constraints**: no compute,
no extensions, `highp`, file < 8 KiB. **Scale/Scope**: 1 GLSL file, 1 Swift twin, 2 test files, 1 audit.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | GLSL ES 3.00 on the existing renderer. | PASS |
| II App-neutral public API | `SurfaceShading` general, documented, in the baseline. | PASS |
| II-a Preserve the reference | Untouched; reference regression in two chunks. | PASS |
| III GPU lifecycle and threads | Tests destroy their hosts; 0 leaked objects asserted. | PASS |
| IV Host-testable, test-first | Twin host-tested; GPU parity against it. | PASS |
| V Implementation before devices | GPU cost is a device-campaign item. | PASS |
| VI Evidence over assertion | Parity and compile evidence on both runtimes. | PASS |
| VII Native, accessible UI | No UI; colours ride on R03-F08 clues. | PASS |
| VIII Public APIs, privacy | Standard GL ES 3.00 only. | PASS |
| IX Bounded untrusted input | Twin refuses out-of-range input; GLSL clamps. | PASS |
| X Licensing and provenance | Original code; standard optics formulas. | PASS |
| XI One app | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Shading by code only, no lookup textures. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture

```text
game fragment shader ──#include "vc/surface.glsl"──▶ vc_rimEmission / vc_thinFilm / vc_ghostFade
                     ──variants VC_RIM, VC_IRIDESCENCE, VC_GHOST (ShaderVariantSet, DefineSet)
CPU twin SurfaceShading (VisualCoreShaderSource) ◀── parity ── SurfaceShaderParityTests (RenderHost, 8-bit read-back)
glow: existing glow layer + emissive pass (R02-F07)
```

## Project Structure

```text
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/surface.glsl              new
Packages/VisualCore/Sources/VisualCoreShaderSource/SurfaceShading.swift                   new  CPU twin, SurfaceShadingError
Packages/VisualCore/Tests/VisualCoreShaderSourceTests/SurfaceShadingTests.swift           new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/SurfaceShaderParityTests.swift new  parity + variants
docs/architecture/shading-audit-round3.md                                                 new
docs/api/visualcore-public-api.txt, shared-feature-map.json, Auto-Creator.md, docs/automatedtesting.md, README.md  modify
```

Interfaces: [contracts/shading-api.md](contracts/shading-api.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

The twin validates ranges and throws; GLSL clamps inputs and returns 0 for zero vectors; `cosθt` uses `max(0, …)`
under the square root; age/life is clamped before `pow`.

## Tests and commands

Host: `swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` (`host-shading`).
Simulators: `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
--destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreRenderingTests/SurfaceShaderParityTests`
(`parity-27`, `parity-26`). Also: `baseline-host`, `baseline-rendering-27`, `rendering-27`, `rendering-26`,
`host-full`, `public-api`, `documented-api`, `reference-1`, `reference-2`, `script-tests`, `docs`.

## Rollback

Revert the commits; additive files only.

## Parallel work and ownership

Agent A: `surface.glsl`, `SurfaceShading.swift` and `SurfaceShadingTests.swift` (one formula owner). Agent B:
`SurfaceShaderParityTests.swift` (after A's formulas are fixed in the contract). The lead: audit, baseline, documents,
runs and commits.

## Complexity Tracking

None.
