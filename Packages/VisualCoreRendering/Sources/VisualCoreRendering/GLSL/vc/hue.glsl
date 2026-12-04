// vc/hue.glsl — VisualCore GLSL library: the hue wheel (feature R03-G03-05 T-R03G0305-006 (agent B);
// FR-R03G0305-003; research D2; contracts/look.md). The port of HueWheel (VisualCoreParameters): step s (any value,
// reduced modulo steps, fractional between wheel colours) has the OKLCh hue h = startRad + 2π · s ÷ steps (mod 2π) at
// lightness l and chroma c, brought into the sRGB gamut by the same 24-step chroma bisection at constant L and h as
// vc_hueRotate of vc/spectral.glsl, and is returned in linear sRGB clamped to 0…1. The uniforms come from
// HueWheel.uniforms (steps, l, c, startRad). GPU parity with the CPU twin is 2/255 per 8-bit channel. Cost: one
// OKLab → linear conversion, plus 25 when the colour leaves the gamut. Includes vc/spectral.glsl.
#ifndef VC_HUE_GLSL
#define VC_HUE_GLSL
#include "vc/spectral.glsl"
highp vec3 vc_hueWheel(highp float wheelStep, highp float steps, highp float l, highp float c, highp float startRad) {
    highp float tau = 6.283185307179586;
    highp float s = mod(wheelStep, steps);
    highp float h = mod(startRad + tau * s / steps, tau);
    highp float chroma = c;
    if (!vc_spectralInGamut(l, chroma, h)) {
        highp float lo = 0.0, hi = chroma;
        for (int i = 0; i < 24; i++) {
            highp float mid = (lo + hi) / 2.0;
            if (vc_spectralInGamut(l, mid, h)) { lo = mid; } else { hi = mid; }
        }
        chroma = lo;
    }
    return clamp(vc_oklabToLinear(vec3(l, chroma * cos(h), chroma * sin(h))), 0.0, 1.0);
}
#endif
