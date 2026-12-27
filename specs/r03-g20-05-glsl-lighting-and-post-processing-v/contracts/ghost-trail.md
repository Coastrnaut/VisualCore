# Contract: R03-G20-05 lift — `GhostTrail` and `vc/ghosttrail.glsl`

Lift of clarify answer Q1 (CLAUDE.md rule 13). **Proposed**: neither file exists at `023c1a8fc`, and no text below has
been compiled. Two real callers: Pendulum Timeglass (R03-G19-05) and Time-Lock Labyrinth (this gate). It is installed
only after R03-G19-05 is recorded, because the first caller's files must be in the repository before they can forward.

## Swift (VisualCoreShaderSource, new file `GhostTrail.swift`)

```swift
// GhostTrail.swift — R03-G20-05 lift (clarify Q1; CLAUDE.md rule 13). The weights of an echo stack: the whole run of a
// body drawn as one echo per tick, fading with the distance from the present and never vanishing. GPU twin
// `vc/ghosttrail.glsl` (VisualCoreRendering).
import Foundation

/// The weights of a stack of echoes, one per tick, around a real-valued present.
///
/// Range: stated per function. Cost: O(1) per call. Deterministic: pure arithmetic, no time and no state.
public enum GhostTrail {
    /// min(1, ghostFloor + (1 − ghostFloor) · fade · opacity), `fade` from `SurfaceShading.ghostFade`.
    ///
    /// Range: `ghostFloor` 0 … 1 and `opacity` ≥ 0 give a value in `ghostFloor` … 1, non-increasing in `age`. An age,
    /// life or curve that the shared fade refuses gives `ghostFloor`. Cost: one power. Deterministic.
    public static func weight(age: Double, life: Double, curve: Double, ghostFloor: Double, opacity: Double) -> Double {
        let fade: Double
        do {
            fade = try SurfaceShading.ghostFade(age: age, life: life, curve: curve)
        } catch {
            fade = 0
        }
        return min(1, ghostFloor + (1 - ghostFloor) * fade * opacity)
    }

    /// max(0, 1 − |tick − present|): 1 on the present, linear to 0 one tick away; the two echoes around a present
    /// between two ticks sum to 1. Range: 0 … 1. Cost: O(1). Deterministic.
    public static func presence(tick: Int, present: Double) -> Double {
        max(0, 1 - abs(Double(tick) - present))
    }

    /// clamp(present − tick, 0, 1): 0 at and after the present, 1 from one tick before it, linear between. Range:
    /// 0 … 1. Cost: O(1). Deterministic.
    public static func past(tick: Int, present: Double) -> Double {
        min(max(present - Double(tick), 0), 1)
    }

    /// The tick of an echo vertex at `coordinate` of a stack whose tick t lies at `origin` + t · `pitch`:
    /// floor((coordinate − origin) ÷ pitch + 0.5).
    ///
    /// Range: any finite coordinate and origin, any finite non-zero pitch of either sign; exact while an echo reaches
    /// less than half a pitch from its centre. The caller owns the scalar: an axis (z, y) or a computed one (a plan
    /// radius). −1 (no tick) when the result is not finite or lies outside Int32. Cost: O(1). Deterministic.
    public static func tick(at coordinate: Double, origin: Double, pitch: Double) -> Int {
        let band: Double = ((coordinate - origin) / pitch + 0.5).rounded(.down)
        return Int32(exactly: band).map { Int($0) } ?? -1
    }
}
```

## API baseline (exactly these 5 lines, module `VisualCoreShaderSource`, none removed)

| Kind | Text |
|---|---|
| enum | `public enum GhostTrail` |
| func | `public static func weight(age: Double, life: Double, curve: Double, ghostFloor: Double, opacity: Double) -> Double` |
| func | `public static func presence(tick: Int, present: Double) -> Double` |
| func | `public static func past(tick: Int, present: Double) -> Double` |
| func | `public static func tick(at coordinate: Double, origin: Double, pitch: Double) -> Int` |

With N the count that `api-before` prints, the count afterwards is N + 5 (predicted; `api-update` shows the lines). No
document states a fixed total, because other gates' lifts move N.

## GLSL (VisualCoreRendering, new file `GLSL/vc/ghosttrail.glsl`)

```glsl
// vc/ghosttrail.glsl — VisualCore GLSL library: the weights of an echo stack around a real-valued present (R03-G20-05
// lift). The CPU twin is GhostTrail (VisualCoreShaderSource), equal within 2/255 per 8-bit channel once a colour is
// scaled by it; vc_ghostTick is exact while an echo reaches less than half a pitch from its centre. ghostFloor is not
// named floor, which would hide the builtin. Cost: one pow for the weight, a few additions otherwise.
#ifndef VC_GHOSTTRAIL_GLSL
#define VC_GHOSTTRAIL_GLSL
#include "vc/surface.glsl"
highp float vc_ghostWeight(highp float age, highp float life, highp float curve, highp float ghostFloor,
                           highp float opacity) {
    return min(1.0, ghostFloor + (1.0 - ghostFloor) * vc_ghostFade(age, life, curve) * opacity);
}
highp float vc_ghostPresence(highp float tick, highp float present) { return max(0.0, 1.0 - abs(tick - present)); }
highp float vc_ghostPast(highp float tick, highp float present) { return clamp(present - tick, 0.0, 1.0); }
highp float vc_ghostTick(highp float coordinate, highp float origin, highp float pitch) {
    return floor((coordinate - origin) / pitch + 0.5);
}
#endif
```

A new include: no existing include and no expanded source of another game changes. `ShaderBundleTests.includes` gains
`vc/ghosttrail.glsl`, so it is compiled alone and with all others. The shared expansion includes `vc/surface.glsl` once.

## Tests

`Packages/VisualCore/Tests/VisualCoreShaderSourceTests/GhostTrailTests.swift` (host, 6):

1. `weightEqualsTheInlineForm`: over ages 0 … 30 in steps of 0.25, both callers' life (6, 8), curve 1.5, floor 0.35 and
   opacities 0.85, 1, 1.15, bit-equal to the expression of `TimeglassShading.ghostWeight` written out in the test.
2. `weightFallsToTheFloorAndStays`: non-increasing in age, exactly `ghostFloor` from `life` on, 0.9025 and 1 at age 0.
3. `refusedFadesGiveTheFloor`: age −1, NaN and infinity, life 0, curve 0.4 and 5.
4. `presencesOfAStepSumToOne`: 121 lower ticks, 19 presents each; `past` 0 at the present and 1 one tick before it.
5. `bandRuleFindsEveryTick`: 121 ticks, offsets −0.10, 0 and 0.10 at pitch 0.25 from 1.60; the same with pitch −0.5 from
   0.20 and offsets ±0.12; the latter bit-equal to `((0.20 − z) ÷ 0.5 + 0.5).rounded(.down)`.
6. `noTickForWildCoordinates`: NaN, infinity, 1e300 and pitch 0 give −1.

`Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/GhostTrailParityTests.swift` (iOS simulator, `ParityRun`
on a 64 × 64 grid, pattern `LevelledParityTests`): weight, presence and past in the three channels over age and
present, within 2/255; a second grid draws `vc_ghostTick ÷ 128` for 121 ticks and both pitches, byte-equal to the twin;
one `PROBE ghost-parity <worst>` line; 0 leaked objects.

## Forwarding in Pendulum Timeglass

| Site (R03-G19-05) | Becomes | Kept |
|---|---|---|
| `TimeglassShading.ghostWeight(age:look:variety:)` | `GhostTrail.weight(age: age, life: look.ghostLife, curve: look.ghostCurve, ghostFloor: look.ghostFloor, opacity: variety.echoOpacity)` | the public function |
| `TimeglassStateUniforms.presence(tick:)`, `sand(tick:)` | `GhostTrail.presence` and `.past` with `present: present.tau` | both functions |
| `TimeglassPartCodes.echoTick(z:)` | `GhostTrail.tick(at: z, origin: TimeglassShading.bandOrigin, pitch: -TimeglassShading.tickPitch)` | the function |
| `pt_echo` | `vc_ghostPast`, `vc_ghostPresence`, `vc_ghostWeight` with the same uniforms | tints, pulse, breath |
| `main` of program 3 | `vc_ghostTick(v_world.z, PT_BAND_ORIGIN, -PT_TICK_PITCH)` | the constants |

The sign moves from the numerator to the pitch: (z − o) ÷ (−p) and (o − z) ÷ p are the same IEEE value, because both
differ from the other in the sign of numerator and denominator only. The model compared 9,801 cases in double and in
single precision: 0 differ. No declaration of the game changes, so its documented count stays.

Proof, in this order:

1. Host: `PendulumTimeglassSceneTests` passes and its pinned look digest `79133aacc352d2eff4b1fcb7652b48272b0e4e6ab7c0…`
   (the value the R03-G19-05 model predicts; the pin in the repository is authoritative) is unchanged.
2. iOS 27.2: `PendulumTimeglassLookParityTests` passes, and `PendulumTimeglassLitStillTests` redraws the five stored
   stills into a scratch folder: `compare_stills.py --limit 0` prints maximum difference 0/255 for all five.
3. If one pixel differs, the GLSL half (last two rows) is reverted by a new commit, the Swift half stays, the reason is
   recorded, and the GLSL has one caller. It then leaves the shared library in the same window and stands in this
   game's shader file until the difference is explained, because a lift needs two real callers (FR-R03G2005-012).

The lift, the forwarding and the proof are one window: no other gate edits these files meanwhile.
