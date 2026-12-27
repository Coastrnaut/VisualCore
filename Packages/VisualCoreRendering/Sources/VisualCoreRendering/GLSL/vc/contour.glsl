// vc/contour.glsl — VisualCore GLSL library: repeated contour lines (feature R04-F05 T-R04F05-020; FR-R04F05-005;
// contracts/shaders.md §P3). The brightness 0 … 1 of an even line at every multiple of `spacing`; `halfWidth` 0 …
// spacing ÷ 4 and `footprint`, the size of one pixel, are in value units. The caller gives the footprint: screen
// derivatives are not used. From a footprint of a quarter spacing the line fades, and from half a spacing on every
// point has the one tone 2 · halfWidth ÷ spacing + 0.5; the bound s * 0.5 of the edge (amendment A1) keeps that tone
// for every larger footprint. Arguments outside their range are clamped. The CPU twin is ContourShading.value
// (VisualCoreShaderSource), equal within 2/255 per 8-bit channel for a value within 512 spacings and a footprint of
// 0.02 spacings or more. Cost: two smoothsteps, no power, no square root. Deterministic. No includes.
#ifndef VC_CONTOUR_GLSL
#define VC_CONTOUR_GLSL
highp float vc_contour(highp float value, highp float spacing, highp float halfWidth, highp float footprint) {
    highp float s = clamp(spacing, 1e-6, 1e6);
    highp float h = clamp(halfWidth, 0.0, s * 0.25);
    highp float p = max(footprint, 0.0);
    highp float d = abs(fract(value / s + 0.5) - 0.5) * s;
    highp float f = clamp(p, s * 1e-4, s * 0.5);
    highp float line = 1.0 - smoothstep(h, h + f, d);
    highp float mean = min((2.0 * h + f) / s, 1.0);
    return mix(line, mean, smoothstep(0.25, 0.5, p / s));
}
#endif
