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
