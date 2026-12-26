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

As installed: `LitShading+Lamp.swift:24` … `:27` (the text above, verbatim).

API baseline (implement amendment I1): +3 entries, none removed (`api-update`): the lamp's first line
`VisualCoreShaderSource | func | public static func lamp(colour: SIMD3<Double>, albedo: Double, base: SIMD3<Double>,
specular: SIMD3<Double>,` (`docs/api/visualcore-public-api.txt:4603`) and the two shared vector array setters below
(`:3045`, `:3046`); `check_public_api.py` counts 6,513 → 6,516 public declarations (`api-before`, `api`, 0
undocumented); the baseline file holds 6,514 → 6,517 lines (one header line).

Fail-closed: not applicable (a pure arithmetic term with no refusal); every caller's inputs are checked looks, and the
callers cap or fit the result.

## Swift (VisualCoreRendering, `ShaderProgram.swift`; implement amendment I1)

```swift
@MainActor public final class ShaderProgram {   // excerpt: the two new members and their private body
    /// Writes the first min(values.count ÷ 2, active size) elements of the `vec2` array uniform `name` from
    /// `values` flattened as (x, y) per element; skipped without a warning when the uniform is absent, not a vec2
    /// array element or `values` holds less than one element. One `glUniform2fv`. Cost: O(values).
    public func setIfPresent(_ name: String, vec2Floats values: [Float])      // ShaderProgram.swift:179
    /// The same for `vec4` arrays, (x, y, z, w) per element. One `glUniform4fv`. Cost: O(values).
    public func setIfPresent(_ name: String, vec4Floats values: [Float])      // ShaderProgram.swift:189
    // One private body for both: type check, clamp to the active size, silent skip.
    private func setVectorArrayIfPresent(_ name: String, _ values: [Float], components: Int, type: Int32,
                                         _ write: (GLint, GLsizei, UnsafePointer<Float>?) -> Void)   // :197
}
```

They follow `setIfPresent(_:floats:)` (`ShaderProgram.swift:167`) and replace the game-local `setVectors` that agent
G found calling GL directly in Color Vaults' drawing; that setter and its `import CVisualCoreGL` were not installed
(Color Vaults uploads `u_rooms` through `vec4Floats:` and `u_tubes`, `u_targets` through `vec2Floats:`,
`ColorVaultsShaders.swift:640`, `:647`, `:649`).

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

As installed: `GLSL/vc/lamp.glsl:5` … `:10` (the text above, verbatim).

`ShaderBundleTests.includes` gains one entry after `"vc/glassfilm.glsl"` (ShaderBundleTests.swift:25 at
`ee11ff416`): line 25 becomes `"vc/glassfilm.glsl", // R03-G10-05 T-R03G1005-030` (its `]` replaced by a comma) and a
new line 26 reads `"vc/lamp.glsl"]   // R03-G16-05 lift (clarify Q6)`, aligned like its neighbours; nothing else in
the file changes (analyze A18). As installed: `ShaderBundleTests.swift:25`, `:26` at `HEAD`.
Its `testLibraryIsBundled` compares the bundled set with that list, and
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
  `PROBE lamp-parity <maxError>`. Measured: `PROBE lamp-parity 0` on iOS 27.2 and 26.5 (`host-rendering-parity`,
  `host-rendering-parity-26`, exit 0).
- `ShaderProgramVectorArrayTests` (VisualCoreRendering, simulator, XCTest; implement amendment I1; 2 tests):
  `testVec2AndVec4ArraysReachEveryPixelInElementOrder` and `testMistypedAbsentShortAndEmptyWritesAreSkipped`; prints
  `PROBE vector-arrays u_quad size 2 u_pair size 3` (both runtimes); in the `--only-testing` lists of
  `host-rendering-parity` and `-26`.
- `LitLampTests` measured: `host-shader-source` exit 0, 4 tests in 1 suite.

## Adoption (research D10)

Polar Waveglass's `WaveglassShading.swift` replaces its seven inline sites by `LitShading.lamp(...)`; its GLSL is not
changed. The other five games keep their sources. Kept at implement (research D10): the seven calls are at
`WaveglassShading.swift:200`, `:206`, `:286`, `:292`, `:296`, `:298`, `:304`; `pw-unchanged` prints the pinned look
digest `3a74d7d8…ec40b1d` (31 tests in 2 suites); the ten pin-hold checks exit 0.

Color Vaults' twin calls the lamp at `VaultShading.swift:190`, `:195`, `:198`, `:200`, `:203`, `:205`; its GLSL
includes `vc/lamp.glsl` (`ColorVaultsShaders.swift:205`) and defines no `vc_` function (`cv-no-vc-copy`).
