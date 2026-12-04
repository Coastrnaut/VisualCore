// vc/fit.glsl — VisualCore GLSL library: the luminance-preserving fit of a linear colour (R03-G04-05 T-R03G0405-034).
// The CPU twin is LitShading.fitted (VisualCoreShaderSource): negative channels go to 0; when a channel exceeds 1 the
// colour moves towards its own Rec. 709 grey y until the largest channel is 1 (c + t · (y − c), t = (peak − 1) ÷
// (peak − y)), white when y ≥ 1. The mix with grey keeps luminance and hue. Kept apart from vc/lighting.glsl so the
// expanded sources that include lighting stay unchanged. No includes. Cost: one division.
#ifndef VC_FIT_GLSL
#define VC_FIT_GLSL
highp vec3 vc_fitLuminance(highp vec3 linear) {
    highp vec3 c = max(linear, vec3(0.0));
    highp float peak = max(c.r, max(c.g, c.b));
    if (peak > 1.0) {
        highp float y = dot(c, vec3(0.2126, 0.7152, 0.0722));
        c = y < 1.0 ? min(c + (peak - 1.0) / (peak - y) * (vec3(y) - c), vec3(1.0)) : vec3(1.0);
    }
    return c;
}
#endif
