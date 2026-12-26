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
