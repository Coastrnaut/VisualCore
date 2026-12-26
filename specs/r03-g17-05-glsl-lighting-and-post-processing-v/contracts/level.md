# Contract: R03-G17-05 lift — `LitShading.levelled` and `vc_litLevelled` (clarify Q1)

Proposed: neither declaration exists at `55bc531ba` (`git grep -n "func levelled"` and `git grep -n vc_litLevelled`
print nothing on 2026-12-26). The term replaces the inline hue-normalised emission of Color Vaults' pool
(`VaultShading.swift:97` … `:101`, `ColorVaultsShaders.swift:255` … `:256`) and serves Photon Orchard's ripe crystals
and full crowns; Pendulum Timeglass's look (R03-G19-05) is its expected third caller.

## Swift (VisualCoreShaderSource, new file `LitShading+Levelled.swift`)

```swift
// LitShading+Levelled.swift — R03-G17-05 lift (clarify Q1, research D0; CLAUDE.md rule 13). The hue-normalised
// emission that Color Vaults' pool wrote inline and Photon Orchard's crystals need: a colour scaled so that its
// relative luminance equals a given level, so twelve hues of unequal luminance glow equally. GPU twin
// `vc_litLevelled` of `vc/level.glsl` (VisualCoreRendering).
import Foundation

extension LitShading {
    /// The colour `colour` scaled to the relative luminance `luminance`: `colour / Y(colour) * luminance`, with Y the
    /// shared ``luminance(_:)``; the zero colour when Y ≤ 0. The hue (channel ratios) is kept.
    ///
    /// The operations and their order are those of the inline site it replaces (`h / y`, then `* k` with the level
    /// formed by the caller first), so an adopting twin's values stay bit for bit.
    ///
    /// - Parameters:
    ///   - colour: A linear RGB colour; channels ≥ 0 in practice (the hue wheel's colours have Y 0.347688 …
    ///     0.399212).
    ///   - luminance: The wanted relative luminance, ≥ 0 in practice (the callers' levels are 0 … 2.5).
    /// - Returns: Linear RGB whose ``luminance(_:)`` equals `luminance` within 1e-12 relative; `.zero` for Y ≤ 0;
    ///   a NaN or infinite input propagates (no refusal: the callers' looks are checked before shading).
    /// - Complexity: O(1), no allocation. Deterministic. GPU parity within 2/255 of `vc_litLevelled` after the fit
    ///   for colours with Y ≥ 1e-3 (the GPU guards Y with max(Y, 1e-5) instead of returning zero).
    public static func levelled(_ colour: SIMD3<Double>, luminance: Double) -> SIMD3<Double> {
        let y: Double = LitShading.luminance(colour)
        guard y > 0 else { return .zero }
        return colour / y * luminance
    }
}
```

The parameter `luminance` shadows the static `luminance(_:)` inside the body, and the compiler refuses the bare call
("cannot call value of non-function type 'Double'", type-checked at analyze), so the body writes
`LitShading.luminance(colour)`.

API baseline: +1 entry, none removed (`api-update`): `VisualCoreShaderSource | func | public static func
levelled(_ colour: SIMD3<Double>, luminance: Double) -> SIMD3<Double>`; `check_public_api.py` prints N at T-001
(`api-before`; 6,560 at analyze) and N + 1 afterwards (`api`; 0 undocumented). When this gate also lifts the translucent
classes (contracts/translucent.md, branch A), that lift's two lines come on top (N + 3).

Fail-closed: not applicable (pure arithmetic with a zero guard); callers' inputs are checked looks and wheel hues.

## GLSL (VisualCoreRendering, new file `GLSL/vc/level.glsl`)

```glsl
// vc/level.glsl — VisualCore GLSL library: the levelled colour (R03-G17-05 lift, clarify Q1). colour scaled to the
// relative luminance `luminance` in linear light; the CPU twin is LitShading.levelled (VisualCoreShaderSource), equal
// within 2/255 per 8-bit channel after vc_fitLuminance for Y(colour) ≥ 1e-3. The guard max(Y, 1e-5) keeps the
// division finite. A new include, so no existing include or expanded source changes. Cost: one dot product and one
// division per call.
#ifndef VC_LEVEL_GLSL
#define VC_LEVEL_GLSL
#include "vc/lighting.glsl"
highp vec3 vc_litLevelled(highp vec3 colour, highp float luminance) {
    return colour / max(vc_litLuminance(colour), 1e-5) * luminance;
}
#endif
```

`vc_litLuminance` is `vc/lighting.glsl:35`; `vc/glass.glsl` includes `vc/lighting.glsl` the same way, and the guard
`VC_LIGHTING_GLSL` keeps a second include empty. No `#version` line (the shared `ShaderLibrary` writes it).

`ShaderBundleTests.includes` gains one entry after `"vc/lamp.glsl"` (ShaderBundleTests.swift:26 at `55bc531ba`):
line 26 becomes `"vc/lamp.glsl",   // R03-G16-05 lift (clarify Q6)` (its `]` replaced by a comma) and a new line 27
reads `"vc/level.glsl"]   // R03-G17-05 lift (clarify Q1)`, aligned like its neighbours. `testLibraryIsBundled` then
matches the bundled set and `testEveryIncludeCompilesAloneAndTogether` compiles it alone and twice together.

## Tests

- `LitLevelledTests` (VisualCore, host, Swift Testing; 5 tests, `Tests/VisualCoreShaderSourceTests/`):
  - `matchesTheFormula`: 12 wheel hues (`HueWheel.z12.linear(step:)`) and a 16 × 16 grid of colours (r = x/15, g =
    0.5 + 0.5 · y/15, b = 0.25) × levels 0, 0.25, 0.56, 1, 2.5 equal `colour / LitShading.luminance(colour) * level`
    bit for bit (`==` per channel);
  - `matchesTheInlinePoolFormula`: 12 hues × levels a in 0.1 … 1.2 (step 0.1) × 64 weights w (0 … 1), the
    shape of Color Vaults' pool (a = poolLevel · poolGlow, w = the radial pool weight), `LitShading.levelled(h,
    luminance: a * w)` equals `h / y * (a * w)` bit for bit (the adoption's proof without importing the game);
  - `luminanceIsTheLevel`: for the 12 hues and levels 0 … 2.5 in 0.25 steps, `luminance(levelled(c, L))` is L within
    1e-12 · max(1, L) (model: error ≤ 2.2e-16);
  - `zeroAndBlackGiveZero`: Y(colour) = 0 (black) and a colour with negative Y (−1, 0, 0) give `.zero`;
  - `nanPropagates`: a NaN level gives NaN channels (documented behaviour).
- `LevelledParityTests` (VisualCoreRendering, simulator, XCTest as `LampParityTests`): a 64 × 64 grid, cell (x, y)
  with colour (0.05 + 0.95 · x/63, 0.5 + 0.5 · y/63, 0.25) (Y ≥ 0.40 > 1e-3) and level 0.5 · (x + y)/126 (0 … 0.5, so
  every result fits below 1 before the fit); GPU `vc_fitLuminance(vc_litLevelled(c, L))` equals
  `LitShading.fitted(LitShading.levelled(c, luminance: L))` within 2/255 per channel; 0 leaked GPU objects; prints
  `PROBE level-parity <maxError>` (`host-rendering-parity` on iOS 27.2 from the export, research D13; iOS 26.5 at
  X-R03-G17).

## Adoption (research D10)

- Color Vaults, CPU twin (always): `VaultShading.pool(hue:q:look:variety:)` keeps its signature and its first two
  lines; its last three lines become

  ```swift
  return LitShading.levelled(h, luminance: look.poolLevel(variety: variety) * poolWeight(q: q, look: look))
  ```

  (the `y` guard moves into the lift). Proof: `cv-unchanged` (the look suites with the pinned digest `5c9ae0cc…0b30`
  and R03-G16-06's highlight twin), `cv-no-level-copy` (no `h / y *` left in `VaultShading.swift`).
- Color Vaults, GLSL (conditional, clarify Q1): `cv_pool` becomes `return vc_litLevelled(h, u_pool.x) *
  cv_poolWeight(q);` and the shared includes gain `#include "vc/level.glsl"`. R03-G16-06's highlighted solved floor
  (`cv_solvedGlass`) repeats the glass expression of `cv_floor`, and both call `cv_pool`, so the edit is checked in both
  places. Kept only if the five iOS 27 lit stills (`cv-stills-27`) and the nine input stills (`cv-input-stills-27`)
  redraw byte-equal (`compare_stills.py --limit 0`) and `cv-sim-27` keeps the look and the highlight parity grids within
  2/255 (iOS 26.5 at X-R03-G17); otherwise `cv-glsl-revert` restores
  `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift` from the pre-adoption commit (never the
  gate's start commit, which may lack R03-G16-06's variants) by a new commit, and research D10 records the failing
  check.
- Photon Orchard: `OrchardShading.crystal`, `crown` and the GLSL `po_shadeLinear` call the lift; no inline copy
  (`po-no-level-copy`).
- Not adopted: every other sealed look (none writes the term).
