// vc/peak.glsl — feature R04-F05 T-R04F05-025 (agent C) (FR-R04F05-008, 010; contracts/shaders.md §P5). The GPU twin of
// `LitShading.capPeak`: the largest channel of a linear colour stays at or below a cap and the hue is kept.
//
//   vc_capPeak(c, cap)   c · min(1, cap ÷ max(peak(c), 1e-5)), peak the largest channel.
//
// Range: finite linear RGB ≥ 0; cap 0 … 1e6. A cap that is negative or not finite counts as 0 (black). Cost: O(1).
// Equal to the CPU twin within 2/255. Pure function: no uniform, texture, loop or include.
#ifndef VC_PEAK_GLSL
#define VC_PEAK_GLSL
highp vec3 vc_capPeak(highp vec3 c, highp float cap) {
    highp float limit = cap > 0.0 && cap < 3.4e38 ? cap : 0.0;
    return c * min(1.0, limit / max(max(c.r, max(c.g, c.b)), 1e-5));
}
#endif
