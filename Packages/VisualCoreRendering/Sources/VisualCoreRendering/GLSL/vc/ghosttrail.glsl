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
