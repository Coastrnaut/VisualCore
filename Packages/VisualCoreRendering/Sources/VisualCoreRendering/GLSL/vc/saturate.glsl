// vc/saturate.glsl — VisualCore GLSL library: a highlighted colour that the fit would draw white shows its role at full
// saturation instead (R03-G08-06 lift M7, from Bessel Fountain's `bf_highlightSaturated` of R03-G07-06). With
// y = 0.2126 r + 0.7152 g + 0.0722 b (Rec. 709) and peak the largest channel of `role`, the result is role ÷ peak when
// y ≥ 1 and peak > 0, else `c` unchanged. The CPU twin is LitShading.saturatedIfWhite (VisualCoreShaderSource); GPU
// parity within 2/255 after the fit (SaturateParityTests). Kept apart from vc/lighting.glsl and vc/highlight.glsl so
// the expanded sources that include them stay unchanged. No includes. Cost: one dot product, two max, one division.
#ifndef VC_SATURATE_GLSL
#define VC_SATURATE_GLSL
highp vec3 vc_saturatedIfWhite(highp vec3 c, highp vec3 role) {
    highp float peak = max(role.x, max(role.y, role.z));
    if (dot(c, vec3(0.2126, 0.7152, 0.0722)) >= 1.0 && peak > 0.0) {
        return role / peak;
    }
    return c;
}
#endif
