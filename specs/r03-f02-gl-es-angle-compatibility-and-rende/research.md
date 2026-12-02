# Research: R03-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 3)

## 0. Read-only audit (2026-12-01; signatures verified in the source)

- **Capability report:** `RenderHost.capabilities: RenderCapabilities` (VisualCoreRendering). Fields used by the table:
  `maxTextureSize: Int`, `maxDrawBuffers: Int?`, `maxColorAttachments: Int?`, `maxSamples: Int?`,
  `fragmentHighp: ShaderPrecision?` (`rangeMin`, `rangeMax`, `precisionBits`, `isSupported`), `extensions: [String]`,
  `reportsColorBufferHalfFloat: Bool`, `floorFindings() -> [FloorFinding]`, `generation: Int?`.
- **Probe drawing:** `ResourceRegistry.makeRenderTarget(width:height:format:depth:label:) throws -> RenderTarget`
  (`TextureFormat` `.rgba8`, `.rgba16f`, `.r8`; `depth: true` adds a 24-bit depth renderbuffer);
  `RenderTarget.readPixels() -> [UInt8]` and `readFloatPixels() -> [Float]` (rows bottom-up, empty on a GL error or a
  stale target); `RenderState.opaque3D` (depth test and write, back-face culling) and `.alphaBlended` in
  VisualCoreShaderSource; `GLState.apply(_ pipeline: Pipeline, resources: ResourceRegistry) -> Bool`;
  `RenderHost.resources: ResourceRegistry`. There is no public multiple-render-target API; GL entry points are
  reachable in tests through `CVisualCoreGL` (`vcgl*`).
- **Existing tests reused:** `RenderCapabilitiesProbeTests` (fresh host, ES 3.0 floors),
  `RenderCapabilitiesPrecisionTests`, the shader library's compile tests (`ShaderValidationTests`, `ShaderProgramTests`,
  `ShaderBundleTests` and the shader family tests in `VisualCoreRenderingTests`), half-float probing in
  `FloatRenderSupport`.
- **Pins:** `External/projectm-ios` at `d93edd178525444f86ed8b9f1e70aee7412871b2`; ANGLE commit
  `29d18232e8031430f1257b7509ceca20d195114d` in `External/projectm-ios/Build/ANGLEFrameworks/ANGLE.json` (Metal only,
  deployment target 26.0); Xcode 27.2 (27B52); runtimes iOS 27.2 (24B8117), iOS 26.5 (23F77).
- **Round 3 families** (catalog `family`): Wave mathematics (12 games), Chromatic logic (7), Temporal puzzles (3),
  Crystal solids (3) — 25 games, each under exactly one family. 20 games' designs name emission, glow or bloom: all of
  Wave mathematics and Chromatic logic, and r03-g21 phase-garden of Temporal puzzles.

## Decisions

- **D1 — Table as tracked JSON, check as test code** (clarification 1).
  `docs/architecture/renderer-requirements-round3.json` (schema 1) is read by `Round3RendererAuditTests`; a small
  decoder and validator live in the test file. Rejected: a public API.
- **D2 — Requirement minimums.** Every family: `depthTarget` 1, `additiveBlend` 1, `fragmentHighp` 23 (precision bits),
  `textureSize` 2048. Families whose catalog design names emission, glow or bloom: `halfFloatTarget` 1 and
  `drawBuffers` 2. The table's `games` lists exactly the catalog ids per entry; a test cross-checks the ids against the
  catalog's Round 3 entries.
- **D3 — Probes.** One probe per family on a 64 × 64 target: (a) depth: a near quad at z −0.5 over a far quad at +0.5
  drawn in the opposite order with `opaque3D`; the centre pixel has the near colour; (b) additive: two overlapping
  quads with additive blending; the overlap is brighter than either alone; (c) half-float: a quad writing 2.0 into an
  `.rgba16f` target reads back above 1.0; (d) two draw buffers: raw GL framebuffer with two colour attachments, one
  draw writes different colours to both, both read back. A family's probe runs the parts its entries need.
- **D4 — Evidence of frames** (clarification 3): `XCTAttachment` per frame plus one `PROBE` line with the SHA-256 of the
  RGBA bytes; the audit copies the lines from the run-check log.
- **D5 — Pin check** (clarification 4): `scripts/check_renderer_pins.py --pins
  docs/architecture/renderer-pins-round3.json` reads `git submodule status`, `ANGLE.json`, `xcodebuild -version` and
  `xcrun simctl list runtimes`; its tests feed fixtures through injectable readers.
- **D6 — No new framework code unless a probe fails.** If a probe fails, the gap is recorded and fixed in the existing
  module under its own task, with the API baseline updated.

## Pre-mortem (all Round 3 families' visual complexity)

Imagine Round 3 failing on the renderer six months on: interference heightfields banded because the half-float target
clamped; emissive passes dark because only the first draw buffer was written; ribbons z-fighting because depth targets
were not requested; prism refraction colours wrong in 16-bit precision. Each failure maps to a probe property here
(half-float value above 1.0, both attachments written, depth order, high precision ≥ 23 bits), so the audit fails
before a game is written. What it cannot catch: device-only limits (memory, thermal, tile memory for MRT); those stay
with the device campaign after ImplementationLock-100.

## Implementation notes

- **N1 — Context loss in the probes (2026-12-01).** As built, `Round3RendererAuditTests.withRetry` reruns a probe once
  in the same context when its read-back comes back empty. It does not wait for a new context generation: the probes run
  inside one scene's setup on a fresh host, and nothing in the test can lose and recreate the context in between. A
  context that stays lost fails the second attempt too, so the probe and the test fail with a message; that is the
  fail-closed outcome the spec asks for. The spec's "next context generation" wording describes a long-running host,
  which the device campaign covers.
- **N2 — Results (2026-12-01).** 22 of 22 table entries passed and 14 probe frames drew on each of iOS 27.2 and 26.5;
  the full VisualCoreRendering run passed 603 tests per runtime; the pins match; verdict no gap, no framework change
  ([audit](../../docs/architecture/renderer-audit-round3.md)).
