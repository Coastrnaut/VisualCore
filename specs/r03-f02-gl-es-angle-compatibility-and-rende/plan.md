# Implementation Plan: R03-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 3)

**Branch**: `r03-f02-gl-es-angle-compatibility-and-rende` (spec directory only; work on `main`) | **Date**: 2026-12-01 |
**Spec**: [spec.md](spec.md)

**Input**: `specs/r03-f02-gl-es-angle-compatibility-and-rende/spec.md` (five clarifications, binding).

## Summary

Re-audit the renderer for Round 3 (disposition reuse). A tracked requirement table names, per family, the GPU features
and minimums; a simulator test reads a fresh host's capability report against it and draws one probe per family
through the existing render targets, read-back and pipeline state, attaching each frame and logging its hash; a local
pin check compares the ANGLE build pin, the ProjectM submodule, Xcode and the runtimes with a tracked pin record; the
shader library's existing compile tests run on both runtimes; the audit document records everything. No framework code
changes unless a probe fails (research D6). Audit: [research.md](research.md) §0.

## Technical Context

**Language/Version**: Swift 6 (tests), Python 3 (pin check), JSON (table, pins).
**Primary Dependencies**: VisualCoreRendering (`RenderHost`, `RenderCapabilities`, `ResourceRegistry`, `RenderTarget`,
`GLState`), VisualCoreShaderSource (`RenderState`, `Pipeline`), `CVisualCoreGL` (test-only GL for the two-attachment
probe).
**Storage**: tracked `docs/architecture/renderer-requirements-round3.json` and `renderer-pins-round3.json` (schema 1).
**Testing**: package tests of VisualCoreRendering on the iOS 27.2 and 26.5 simulators; script tests for the pin check.
**Target Platform**: iOS 26+ simulators (device values later, in the device campaign).
**Performance Goals**: the audit tests run in under 60 s per runtime; probe targets 64 × 64 (≤ 16 MiB in total).
**Constraints**: no second renderer, no ANGLE change, no public API unless a gap is found.
**Scale/Scope**: 4 families, 25 games, 5 to 6 table entries per family, 4 probes per runtime.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | Probes use the existing OpenGL ES → ANGLE → Metal path; nothing replaced. | PASS |
| II App-neutral public API | No public API added (D1); baseline unchanged unless a gap fix needs one. | PASS |
| II-a Preserve the reference | `External/projectm-ios` untouched; reference regression in two chunks. | PASS |
| III GPU lifecycle and threads | Probes run on the main actor with the host's context current; targets released in `defer`. | PASS |
| IV Host-testable, test-first | Table validation and pin logic are host-testable (JSON decoding, script tests with fixtures). | PASS |
| V Implementation before devices | Device values are a device-campaign item after ImplementationLock-100. | PASS |
| VI Evidence over assertion | Results come from run-check logs (PROBE lines) and result bundles, not from the plan. | PASS |
| VII Native, accessible UI | No UI. | PASS |
| VIII Public APIs, privacy, truthful capabilities | Public Apple APIs only; capability values are simulator context, labelled so. | PASS |
| IX Bounded untrusted input | Invalid tables are refused before use; the pin check refuses malformed records. | PASS |
| X Licensing and provenance | No new content; frames are code-drawn. | PASS |
| XI One app, stable identity | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Probe frames are drawn by code. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
docs/architecture/renderer-requirements-round3.json ──decode+validate──▶ Round3RendererAuditTests
                                                                          │ RenderHost(scene:) on the simulator
                                                                          ├─▶ capabilities ──check──▶ results per entry
                                                                          └─▶ probes (RenderTarget, GLState.apply,
                                                                              readPixels / readFloatPixels, vcgl MRT)
                                                                                └─▶ XCTAttachment + PROBE log line
docs/architecture/renderer-pins-round3.json ──▶ scripts/check_renderer_pins.py ◀── git, ANGLE.json, xcodebuild, simctl
run-check logs ──copied──▶ docs/architecture/renderer-audit-round3.md
```

Dependency direction: tests → VisualCoreRendering → VisualCoreShaderSource; nothing new in the packages' graph. CPU and
renderer isolation: the audit has no gameplay state; the probes hold no game truth.

## Project Structure

```text
docs/architecture/renderer-requirements-round3.json                                new     the table (schema 1)
docs/architecture/renderer-pins-round3.json                                        new     the pin record (schema 1)
docs/architecture/renderer-audit-round3.md                                         new     the audit
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round3RendererAuditTests.swift new  check, probes, invalid tables
scripts/check_renderer_pins.py                                                     new     the pin check
scripts/tests/test_check_renderer_pins.py                                          new     pin check tests (fixtures)
scripts/test_scripts.py                                                            modify  TOOLS list gains the tool
Auto-Creator.md §13 (Rnn-F02 row), docs/automatedtesting.md, README.md            modify
```

The test bundle reads the JSON table: the test locates it from `#filePath` up to the repository root (as other
repository-reading tests do), so no resource is added to the package.

## Interfaces (test-internal and tool)

[contracts/audit.md](contracts/audit.md): the table decoder and its refusals, the check's result values, the probe
properties, the `PROBE` line, and the pin-check CLI and exit codes.

## Context lifecycle and fail-closed paths

A probe creates its targets after the host exists and releases them in `defer`; a target that cannot be made (budget,
incomplete framebuffer) is a failed entry with the thrown error, never a skipped one. A read-back that returns empty (GL
error, stale generation) fails the probe. Context loss: the probe retries once on the next generation (spec edge case).
A feature the report says is unavailable makes the probe report "unavailable" and write no frame (FR-R03F02-007).

## Numeric stability

Pixel properties use thresholds with margins: depth order compares exact colours (no blending); additive brightening
requires the overlap's channel to exceed each input by at least 20/255; the half-float value must read above 1.5 for a
written 2.0; precision needs `precisionBits ≥ 23`.

## Tests by layer and commands

- **Host:** `python3 -m unittest discover -s scripts/tests -p test_check_renderer_pins.py` (fixtures, altered cases).
- **Package (iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
  VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  VisualCoreRenderingTests/Round3RendererAuditTests`; the shader compile tests are part of the full rendering run.
- **Machine:** `python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round3.json`.
- No app UI tests (no UI). XcodeGen: no target link changes. Device automation: prepared, disabled (device values in the
  device campaign).

Evidence names: `audit-27`, `audit-26`, `pins`, `pins-tests`, `rendering-27`, `rendering-26`, `public-api`,
`reference-1`, `reference-2`, `script-tests`, `docs`. Commands in [quickstart.md](quickstart.md).

## Rollback

Revert the commits; nothing in the framework changes unless a gap fix was needed, which has its own commit.

## Parallel work and ownership

Agent A: the test file. Agent B: the pin check, its tests and the pin record. The lead: the requirement table (from the
catalog), the audit document, `test_scripts.py`, every run and commit.

## Complexity Tracking

None.
