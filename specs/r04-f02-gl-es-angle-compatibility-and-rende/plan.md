# Implementation Plan: R04-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 4)

**Branch**: `r04-f02-gl-es-angle-compatibility-and-rende` (spec directory only; work on `main`) | **Date**: 2026-12-23 |
**Spec**: [spec.md](spec.md)

**Input**: `specs/r04-f02-gl-es-angle-compatibility-and-rende/spec.md` (five clarifications of 2026-12-23, binding).

## Summary

Re-audit the renderer for Round 4 (disposition reuse, modelled on R03-F02).

- **Table:** a tracked Round 4 requirement table of 48 entries, generated from the catalog by the clarified per-game
  decision and checked by a short script.
- **Test:** a new simulator test, `Round4RendererAuditTests`, reads a fresh host's capability report against the
  table. It draws 32 probe parts per runtime, reusing Round 3's internal helpers, plus three new raw-GL probes:
  stencil, instancing and depth texture.
- **Pins:** a Round 4 pin record on Xcode 27.3 (27C47), checked by the existing `check_renderer_pins.py` with one
  additive option for the probe count.
- **Audit document:** records everything.

No public API changes (research D6). The simulator runs and reference-2 wait on the owner's Developer Tools step,
like R03-G10-01 … R03-G25-01. Audit: [research.md](research.md) §0.

## Technical Context

**Language/Version**: Swift 6 (tests), Python 3 (table generator, pin check), JSON (table, pins).
**Primary Dependencies**: VisualCoreRendering (`RenderHost`, `RenderCapabilities`, `ResourceRegistry`, `RenderTarget`,
`GLState`), VisualCoreShaderSource (`RenderState`, `Pipeline`), `CVisualCoreGL` (test-only raw GL for the stencil,
instancing, depth-texture and two-attachment probes), `Round3RendererAuditTests` (internal static helpers, same test
target).
**Storage**: tracked `docs/architecture/renderer-requirements-round4.json` and `renderer-pins-round4.json` (schema 1).
**Testing**: the VisualCoreRendering package tests on the iOS 27.2 and 26.5 simulators; script tests for the generator
and the pin check.
**Target Platform**: iOS 26+ simulators (device values later, in the device campaign).
**Performance Goals**: the audit test runs in under 60 s per runtime; probe targets 64 × 64; ≤ 16 MiB GPU memory per
probe; the instancing probe draws 4 instances (≤ 64).
**Constraints**: no second renderer, no ANGLE change, no public API; Round 3's test file and records unchanged.
**Scale/Scope**: 8 families, 25 games, 48 table entries, 32 probe parts per runtime (64 `PROBE` lines).

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | Probes use the existing OpenGL ES → ANGLE → Metal path; nothing replaced. | PASS |
| II App-neutral public API | No public API added (D6); baseline unchanged. | PASS |
| II-a Preserve the reference | `External/projectm-ios` untouched; reference regression in two chunks. | PASS |
| III GPU lifecycle and threads | Probes run on the main actor with the host's context current; GL objects deleted in `defer`. | PASS |
| IV Host-testable, test-first | Table generation, table validation and pin logic are host-testable (script tests, in-memory decoding). | PASS |
| V Implementation before devices | Device values are a device-campaign item after ImplementationLock-100. | PASS |
| VI Evidence over assertion | Results come from run-check logs (PROBE lines), not from the plan; held runs stay unticked. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy, truthful capabilities | Public Apple APIs only; simulator values labelled as such. | PASS |
| IX Bounded untrusted input | Invalid tables are refused before use; the pin check refuses malformed records. | PASS |
| X Licensing and provenance | No new content; frames are code-drawn. | PASS |
| XI One app, stable identity | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Probe frames are drawn by code. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
docs/catalog/experience-catalog.json ──scripts/renderer_requirements_round4.py──▶ renderer-requirements-round4.json
                                                  (--check: regenerate and compare)        │
                                                                     decode+validate (r04-) ▼
                                                                         Round4RendererAuditTests
                                                     RenderHost(scene:) on the simulator │
                                     ├─▶ capabilities ──check──▶ result per entry (48)
                                     └─▶ probes: Round3 helpers (depth, additive, halfFloat, twoDrawBuffers)
                                                 + new raw GL (stencil, instancing, depthTexture)
                                                   └─▶ XCTAttachment + PROBE line (32 per runtime)
docs/architecture/renderer-pins-round4.json ──▶ check_renderer_pins.py --probes-per-runtime 32 ◀── git, ANGLE.json,
                                                                                         xcodebuild, simctl
run-check logs ──copied──▶ docs/architecture/renderer-audit-round4.md
```

Dependency direction: tests → VisualCoreRendering → VisualCoreShaderSource; nothing new in the package graph. CPU and
renderer isolation: the audit holds no gameplay state.

## Project Structure

```text
docs/architecture/renderer-requirements-round4.json                                 new     the table (48 entries)
docs/architecture/renderer-pins-round4.json                                         new     the pin record
docs/architecture/renderer-audit-round4.md                                          new     the audit
scripts/renderer_requirements_round4.py                                             new     table generator + --check
scripts/tests/test_renderer_requirements_round4.py                                  new     generator tests
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4RendererAuditTests.swift  new  check, probes, refusals
scripts/check_renderer_pins.py                                                      modify  --probes-per-runtime (14)
scripts/tests/test_check_renderer_pins.py                                           modify  tests for the option
scripts/test_scripts.py                                                             modify  TOOLS gains the generator
docs/automatedtesting.md, README.md                                                 modify
```

## Interfaces (test-internal and tool)

[contracts/audit.md](contracts/audit.md): the generator CLI, the table decoder and its refusals, the check's result
values, the probe properties, the `PROBE` line, and the pin-check option.

## Context lifecycle and fail-closed paths

- **Target lifetime:** a probe makes its targets after the host exists and deletes its raw GL objects (framebuffer,
  renderbuffer, textures, buffers, vertex array) in `defer`.
- **Incomplete framebuffer:** a failed probe with the status in hex, never a skipped one.
- **Read-back:** an empty read-back fails the probe after Round 3's single retry (`withRetry`).
- **Unavailable feature:** a probe whose feature the report says is unavailable reports "unavailable" and writes no
  frame (FR-R04F02-007); a test forces this with a stub report.

## Numeric stability

Pixel properties use exact colours and no blending in the new probes:

- **Stencil:** the masked inside equals the draw colour and the outside the clear colour. The reported stencil size is
  ≥ 8.
- **Instancing:** each of 4 quadrant centres equals the draw colour and the target centre (between the quads) the clear
  colour. With the divisor missing, all 4 instances overlap and 3 quadrants stay clear (counterexample 2).
- **Depth texture:**
  - Pass 1 draws a far and a near quad (z +0.5 and −0.5).
  - Pass 2 samples the depth texture into an `.rgba8` target.
  - The sampled red byte at the centre lies within ±2 of the near depth's window value 0.25 × 255 ≈ 64.

## Tests by layer and commands

- **Host:**
  - `python3 scripts/renderer_requirements_round4.py --check`;
  - `python3 -m unittest discover -s scripts/tests -p 'test_renderer_requirements_round4.py'`;
  - `python3 -m unittest discover -s scripts/tests -p test_check_renderer_pins.py`;
  - `python3 scripts/test_scripts.py`.
- **Package (iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
  VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  VisualCoreRenderingTests/Round4RendererAuditTests`, plus `Round3RendererAuditTests` unchanged and the full rendering
  run for the shader compile tests.
- **Machine:** `python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round4.json`, and the
  same for the Round 3 record (its Xcode difference is recorded, not repaired).
- **Not run here:** no app UI tests (there is no UI) and no XcodeGen target link changes. Device automation is
  prepared and disabled.

Evidence names: `table`, `table-tests`, `pins`, `pins-round3`, `pins-tests`, `audit-27`, `audit-26`, `rendering-27`,
`rendering-26`, `public-api`, `reference-1`, `reference-2`, `script-tests`, `docs`, `audit-doc`. Commands in
[quickstart.md](quickstart.md).

## Rollback

Revert the commits; nothing in the framework changes.

## Parallel work and ownership

- **Agent A:** `Round4RendererAuditTests.swift`.
- **Agent B:** the generator script and its tests.
- **Agent C:** the pin-check option and its tests.
- **The lead:** the table (run of the generator), the pin record, the audit document, `test_scripts.py`, the docs,
  every run and commit.

## Complexity Tracking

None.
