# Contract: R03-G16-05 lift — `LitShading.lamp` and `vc_litLamp` (clarify Q6)

## Swift (VisualCoreShaderSource, new file `LitShading+Lamp.swift`)

```swift
// LitShading+Lamp.swift — R03-G16-05 lift (clarify Q6, research D0; CLAUDE.md rule 13). The lamp term that six
// round-three games wrote inline (Bessel Fountain, Color Alchemy Spires, Gradient Locksmith, Phase Prism, Polar
// Waveglass, Standing Wave Garden): a surface colour lit by the shared base term plus an emitted core, with the grey
// specular added. GPU twin `vc_litLamp` of `vc/lamp.glsl` (VisualCoreRendering).
import Foundation

extension LitShading {
    /// The lamp term `colour · (albedo · base + core) + specular`: a colour lit by `base` at `albedo`, plus an
    /// emitted `core` in the same colour, plus the specular highlight. Uncapped: the caller caps it
    /// (``capLuminance(_:cap:)``) or lets the glow take it, then fits and encodes.
    ///
    /// The operations and their order are those of the inline sites it replaces (`albedo * base`, then `+ core` on
    /// every channel, then `colour *`, then `+ specular`), so an adopting twin's values stay bit for bit.
    ///
    /// - Parameters:
    ///   - colour: The linear RGB colour of the surface and of its emission; channels ≥ 0 in practice.
    ///   - albedo: The share of the base light the surface reflects, ≥ 0 in practice.
    ///   - base: The base term ``base(normal:toViewer:light:)`` (linear RGB, 0 … 5).
    ///   - specular: The specular colour, usually ``specular(normal:toViewer:light:)`` on every channel.
    ///   - core: The emitted gain added to every channel of the lit term before the colour is applied.
    /// - Returns: Linear RGB, unbounded above; a NaN or infinite input propagates (no refusal: the callers' looks are
    ///   checked before shading).
    /// - Complexity: O(1), no allocation. Deterministic. GPU parity within 2/255 of `vc_litLamp` after the fit.
    public static func lamp(colour: SIMD3<Double>, albedo: Double, base: SIMD3<Double>, specular: SIMD3<Double>,
                            core: Double) -> SIMD3<Double> {
        colour * (albedo * base + SIMD3<Double>(repeating: core)) + specular
    }
}
```

API baseline: +1 line, `VisualCoreShaderSource | func | public static func lamp(colour: SIMD3<Double>, albedo: Double,
base: SIMD3<Double>, specular: SIMD3<Double>,` (the declaration's first line); 6,513 → 6,514 declarations.

Fail-closed: not applicable (a pure arithmetic term with no refusal); every caller's inputs are checked looks, and the
callers cap or fit the result.

## GLSL (VisualCoreRendering, new file `GLSL/vc/lamp.glsl`)

```glsl
// vc/lamp.glsl — VisualCore GLSL library: the lamp term (R03-G16-05 lift, clarify Q6). colour · (albedo · base +
// core) + spec in linear light, uncapped; the CPU twin is LitShading.lamp (VisualCoreShaderSource), equal within
// 2/255 per 8-bit channel after vc_fitLuminance. A new include, so no existing include or expanded source changes.
// Cost: one multiply-add per channel.
#ifndef VC_LAMP_GLSL
#define VC_LAMP_GLSL
highp vec3 vc_litLamp(highp vec3 colour, highp float albedo, highp vec3 base, highp vec3 spec, highp float core) {
    return colour * (albedo * base + vec3(core)) + spec;
}
#endif
```

`ShaderBundleTests.includes` gains one entry after `"vc/glassfilm.glsl"` (ShaderBundleTests.swift:25 at
`ee11ff416`): line 25 becomes `"vc/glassfilm.glsl", // R03-G10-05 T-R03G1005-030` (its `]` replaced by a comma) and a
new line 26 reads `"vc/lamp.glsl"]   // R03-G16-05 lift (clarify Q6)`, aligned like its neighbours; nothing else in
the file changes (analyze A18). Its `testLibraryIsBundled` compares the bundled set with that list, and
`testEveryIncludeCompilesAloneAndTogether` compiles every include alone and twice together. The include has no
`#version` line: the shared `ShaderLibrary` writes `#version 300 es` first in every expanded source.

## Tests

- `LitLampTests` (VisualCore, host, Swift Testing; 4 tests):
  - `matchesTheFormula`: a 16 × 16 grid of colours, albedos 0, 0.15, 0.30, bases from `LitShading.base` over 8
    normals, speculars 0 … 0.35 and cores 0 … 1.6 equals `colour * (albedo * base + SIMD3(repeating: core)) +
    specular` bit for bit (`==` on every channel);
  - `zeroCoreIsTheLitTerm`: core 0 gives `colour * albedo * base + specular` within 1e-15 per channel;
  - `coreAddsTheColour`: lamp(core k) − lamp(core 0) = colour · k within 1e-12;
  - `nanPropagates`: a NaN core gives NaN channels (documented behaviour).
- `LampParityTests` (VisualCoreRendering, simulator, XCTest as `SaturateParityTests`): a 64 × 64 grid, cell (x, y)
  with colour (x/63, 0.5 + 0.5 · y/63, 0.25), albedo 0.15 or 0.30 by x mod 2, base (0.03 + 0.97 · y/63) per channel,
  spec 0.35 · x/63, core 1.6 · (x + y)/126; GPU `vc_fitLuminance(vc_litLamp(...))` equals the twin
  `LitShading.fitted(LitShading.lamp(...))` within 2/255 per channel; 0 leaked GPU objects; prints
  `PROBE lamp-parity <maxError>`.

## Adoption (research D10)

Polar Waveglass's `WaveglassShading.swift` replaces its seven inline sites by `LitShading.lamp(...)`; its GLSL is not
changed. The other five games keep their sources.
