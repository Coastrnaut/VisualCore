# Feature Specification: R03-F05 — Shader variant compilation and emissive pass (Round 3)

**Feature Branch**: `r03-f05-shader-variant-compilation-and-emis` (spec directory only; work stays on `main`)

**Created**: 2026-12-01

**Status**: Draft

**Ledger gate**: R03-F05 (migration ledger, shared round feature) · FR-R03F05-###, SC-R03F05-###, T-R03F05-###

**Input**: the archived R3-F05 `/speckit-specify` prompt (docs/archive/planning/rounds/round3.md) with the canonical
overrides of the invocation.

Canonical overrides:
- **Disposition (Auto-Creator.md section 13.5, row Rnn-F05):** extend — shader variants and the emissive pass on top
  of R02-F06 and R02-F07. No compute shaders and no Metal backend rewrite (the source boundary).
- **Superseded source items:** "no IAP" (one USD 1.99 non-consumable, UA-F08); a completed earlier device campaign as
  prerequisite (devices only after ImplementationLock-100). **Device-only items:** the GPU cost of the surface shading
  on D1–D3 (device campaign). **Owner-only:** none.
- **Who the users are:** the engineer writing the 25 Round 3 games, who needs the family looks (normal-based emission,
  iridescent glass, ghost trails) as shared, tested GLSL ES 3.00 functions rather than 25 private copies; and the
  player, who sees the same colours on every device.
- **What exists today (read-only audit of 2026-12-01, names verified):** VisualCoreShaderSource has `ShaderLibrary`
  (`#include` expansion, `#version 300 es`, 64 KiB and depth limits), `DefineSet`, `ShaderVariantSet` (up to 6 switches,
  8 values each, 64 combinations), `PrecisionPolicy`, `UniformLayout`, `RenderState`. VisualCoreRendering's GLSL
  library (`GLSL/vc/`) has `color`, `palette`, `hash`, `noise`, `sdf`, `sdfshape`, `field`, `sky`, `clue` and `spectral`
  (OkLab, hue rotation, colour-vision simulation). VisualCoreEffects has the R02-F07 `emissive` pass (bright extraction,
  half/quarter-resolution blur, exposure, tone mapping, premultiplied composite) and the premultiplied glow-layer
  path; R03-F02 proved half-float targets and two draw buffers on both simulators.
- **Missing for Round 3** (catalog `design.geometry` and `design.hero_art`): normal-based (rim) emission for Wave
  mathematics membranes and Chromatic logic edges; thin-film iridescence for "iridescent" shells, tori and membranes
  (Wave, Chromatic, Crystal); a ghost/trail fade for Temporal puzzles' snapshots and motion trails; and one compiled
  variant set that combines them, proven on both runtimes.
- **Reused without new code:** the emissive bloom pass and the premultiplied glow layer (selective glow is drawn as its
  own layer); hue transforms and OkLab (`spectral.glsl`); the variant and define machinery.
- **Deferred with reason:** a multiple-render-target emission path (colour and emission in one draw). The glow-layer
  path already gives selective emission; an MRT path is an optimisation whose cost and benefit can only be measured on
  devices, and R03-F06 (batching) is the right place to revisit it.

## Clarifications

### Session 2026-12-01

- Q: Which thin-film model is used? → A: Two-beam interference sampled at three wavelengths (red 650 nm, green 532 nm,
  blue 450 nm): the refracted cosine `cosθt = sqrt(1 − (1 − cos²θ) / n²)`, the phase `δ(λ) = 4π · n · d · cosθt / λ`
  and the reflectance `R(λ) = 0.5 · (1 − cos δ(λ))` per channel, so each channel lies in 0…1 by construction. Rejected:
  spectral integration over many wavelengths (too costly per fragment) and lookup textures (an asset, and not
  code-only).
- Q: What are the exact rim and ghost formulas? → A: Rim `intensity · pow(1 − clamp(dot(n̂, v̂), 0, 1), power)` with
  normalised inputs and 0 when either input is the zero vector; ghost `pow(1 − clamp(age / life, 0, 1), curve)`.
- Q: What tolerance does GPU–CPU parity use? → A: The existing parity pattern of `SpectralShaderTests`
  (`FullScreenShaderScene`, 8-bit read-back): each value is mapped to 0…1 (rim divided by its intensity) and compared
  with `round(cpu × 255)` within 2 per channel. Rejected: a half-float target (a second read-back path for no stronger
  claim; the 8-bit pattern is already proven on both runtimes).
- Q: How does the parity test feed many inputs to the GPU without textures? → A: A 64 × 64 grid of cells; each cell
  derives its inputs from its (x, y) by a formula shared by the shader and the CPU twin (for example cosθ = (x + 0.5) /
  64, thickness = 100 + 900 · y / 63); no input texture or uniform array.
- Q: Where do the CPU twin and the variant shader live? → A: The CPU twin `SurfaceShading` is pure Swift in
  VisualCoreShaderSource (host-testable, with typed range errors); the variant test source is a test fragment shader
  that includes `vc/surface.glsl` and branches on `VC_RIM`, `VC_IRIDESCENCE` and `VC_GHOST` with `#if`, compiled
  through the existing `ShaderVariantSet` and `DefineSet`. Rejected: shipping a production surface shader here (each
  game composes its own; R03-F06 and the games own that).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A membrane glows at its silhouette (Priority: P1)

The engineer writing Standing Wave Garden adds rim emission so the membrane's edges glow where the surface turns away
from the viewer.

**Independent Test**: the GLSL function and its CPU twin agree within a stated tolerance on a fixed 64 × 64 grid of
normal/view pairs, read back from the rendered frame on both runtimes; facing-on gives 0 emission, grazing gives the
full intensity.

### User Story 2 - A shell shimmers iridescently (Priority: P1)

The engineer writing Aurora Geode colours a shell with thin-film iridescence that changes with viewing angle and film
thickness.

**Independent Test**: GPU and CPU agree within tolerance for fixed angle/thickness pairs on both runtimes; the colour is
finite and within 0…1, and it varies with thickness: at normal incidence the sweep 100…1,000 nm passes through at least
3 colours whose dominant channel differs (thin-film colour cycles with thickness; it is not monotonic).

### User Story 3 - A ghost fades out over its lifetime (Priority: P2)

The engineer writing Pendulum Timeglass fades ghost snapshots and trail points by age.

**Independent Test**: the fade is 1 at age 0, 0 at the end of life, monotonic in between, and equal on GPU and CPU.

### User Story 4 - One variant set covers the Round 3 surfaces (Priority: P1)

The engineer compiles the Round 3 surface shader with switches for rim, iridescence and ghost, and every combination
compiles and links on both runtimes.

**Independent Test**: all combinations (2 × 2 × 2 = 8) compile and link on iOS 27.2 and 26.5; an invalid switch value
is refused before compilation.

### User Story 5 - The audit names reuse and the deferral (Priority: P2)

The engineer sees which existing effects and GLSL files serve each family, the new functions, and why MRT is deferred.

**Independent Test**: the audit lists the four families, the reused and new pieces, and the deferral; every named file
exists.

### Edge Cases

- Normal and view not normalised: the functions normalise their inputs; a zero vector gives 0 emission, not NaN.
- Thickness outside the stated range is clamped to the range in GLSL and refused by the CPU twin's typed range check
  in tests (GLSL cannot throw).
- Age below 0 or above life: fade clamps to 1 and 0.
- Precision: the functions are written for `highp` (R03-F02 proved 23-bit fragment precision on both runtimes).
- No user interface; accessibility: the iridescent and rim colours sit on top of the games' colour-independent clues
  (R03-F08); stated.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03F05-001**: A new GLSL ES 3.00 library file MUST provide rim emission `vc_rimEmission(normal, toViewer, power,
  intensity)` returning a scalar in 0…intensity.
- **FR-R03F05-002**: The library MUST provide thin-film iridescence `vc_thinFilm(cosTheta, thicknessNm, filmIndex)`
  returning a linear RGB reflectance in 0…1 per channel for thickness 100…1,000 nm and film index 1.2…2.0.
- **FR-R03F05-003**: The library MUST provide a ghost fade `vc_ghostFade(age, life, curve)` returning 1 at age 0 and 0
  at age ≥ life, monotonic in between.
- **FR-R03F05-004**: Each function MUST have a pure CPU twin that computes the same formula in `Double`.
- **FR-R03F05-005**: GPU results read back from the rendered frame MUST equal the CPU twin within a stated tolerance
  on a fixed set of inputs on both simulator runtimes.
- **FR-R03F05-006**: A Round 3 surface variant set with the switches `VC_RIM`, `VC_IRIDESCENCE` and `VC_GHOST` (values
  0, 1) MUST compile and link every combination on both runtimes.
- **FR-R03F05-007**: An invalid variant value MUST be refused before compilation by the existing variant machinery.
- **FR-R03F05-008**: The new file MUST pass the library's include and size limits and add no `#version` line of its own.
- **FR-R03F05-009**: Every new public declaration MUST be documented with range, tolerance and cost, and be in the API
  baseline.
- **FR-R03F05-010**: The audit document MUST map the four families to the reused effects and GLSL files, the new
  functions and the MRT deferral.
- **FR-R03F05-011**: No compute shader, extension-only feature or second renderer MUST be introduced.
- **FR-R03F05-012**: The reference regression MUST pass in two chunks after the change.

### Input schema

- Rim: normal and toViewer vec3 (any length, normalised inside), power 0.5…16, intensity 0…16.
- Thin film: cosTheta 0…1, thicknessNm 100…1,000, filmIndex 1.2…2.0 (GLSL clamps; CPU twin refuses out of range).
- Ghost: age ≥ 0, life > 0, curve 0.5…4 (exponent).
- Variant switches: `VC_RIM`, `VC_IRIDESCENCE`, `VC_GHOST` ∈ {0, 1}.

### Key Entities

- **Surface library file** (`vc/surface.glsl`) and its **CPU twin** (`SurfaceShading`).
- **Round 3 surface variant set** (8 combinations).

## Success Criteria *(mandatory)*

- **SC-R03F05-001**: GPU and CPU agree within the stated tolerance on 100% of at least 24 fixed inputs per function on
  2 of 2 runtimes.
- **SC-R03F05-002**: Rim emission is 0 facing-on and equal to the intensity at grazing (±tolerance).
- **SC-R03F05-003**: The ghost fade is 1 at age 0, 0 at life, and monotonic over 64 samples.
- **SC-R03F05-004**: Thin-film reflectance is finite and within 0…1 for 100% of a 10 × 10 grid of (cosTheta, thickness).
- **SC-R03F05-005**: 8 of 8 variant combinations compile and link on 2 of 2 runtimes; 1 invalid value is refused.
- **SC-R03F05-006**: CPU twin refusals: at least 6 out-of-range cases throw their typed error.
- **SC-R03F05-007**: The API check shows only added lines and 0 undocumented declarations; the reference regression
  passes 7 of 7.
- **SC-R03F05-008**: The audit names 4 of 4 families and every named file exists.

## Replay, invalid actions, UI and limits

- **Replay strategy:** the shading functions are pure functions of their inputs (no time or random input); the CPU twin
  is the reference; parity is checked per runtime with a tolerance (GPU arithmetic is not bit-identical).
- **Invalid action:** out-of-range variant values are refused before compilation; CPU twin inputs out of range throw.
- **UI behaviour:** none.
- **Limits:** the new GLSL file stays under 8 KiB; the parity tests use 64 × 64 frames; each test class runs in under 30
  s per runtime.

## Counterexamples

1. A rim term written as `1 − dot(n, v)` without normalising goes above 1 for scaled normals and flashes: normalising
   and clamping keep it in range.
2. A thin-film formula evaluated in `mediump` bands visibly at 10-bit mantissa: the function requires `highp` and the
   parity tolerance catches a `mediump` regression.
3. A ghost fade using `pow(1 − t, curve)` with t slightly above 1 gives NaN on some drivers: clamping t to 0…1 first
   avoids it.

## Rejection as a duplicate

No second bloom, tone mapping, hue or variant system: those are reused. Only the three shading functions, their twins
and one variant set are added.

## Exit gates

Every Spec Kit step with its skill; the host tests of the CPU twin, the GPU parity and variant tests on iOS 27.2 and
26.5, the API check and the reference regression in two chunks pass with run-check evidence; the gate is sealed and
recorded.

## Proposed files (not yet built)

- `Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/surface.glsl`
- `Packages/VisualCore/Sources/VisualCoreShaderSource/SurfaceShading.swift` (CPU twin) and
  `Packages/VisualCore/Tests/VisualCoreShaderSourceTests/SurfaceShadingTests.swift`
- `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/SurfaceShaderParityTests.swift` (GPU parity and variants)
- `docs/architecture/shading-audit-round3.md`

## Assumptions

- R03-F02's results (half-float targets, 23-bit fragment precision) hold for these functions on both simulators.
- Source provenance: the archived R3-F05 prompt, the catalog's design fields, Auto-Creator.md section 13.5, features
  206 (R02-F06) and 207 (R02-F07), R03-F02.
