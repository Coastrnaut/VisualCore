// vc/disperse.glsl — VisualCore GLSL library: dispersed rays (feature R04-F05 T-R04F05-017; FR-R04F05-004;
// contracts/shaders.md §P2). One refraction per colour channel at one facet, for `ratios` = n(outside) ÷ n(inside) of
// red, green and blue (1 / 1.52 entering glass, 1.52 leaving it). `incident` points into the surface: a caller with a
// direction to the viewer passes its negative. The normal may point to either side. A channel above its critical angle
// takes the mirror direction, so no direction is ever zero; GLSL's own refract() gives zero there and is not used.
// Ratios are clamped to 0.5 … 2. The CPU twin is DispersionShading.rays (VisualCoreShaderSource), equal within 2/255
// per 8-bit channel after 0.5 + 0.5 · d; it throws where this file clamps or falls back. Cost: at most five square
// roots per call. Deterministic. No includes.
#ifndef VC_DISPERSE_GLSL
#define VC_DISPERSE_GLSL
// One channel; i and n are unit vectors, n against i, c = -n.i, sin2 = 1 - c*c.
highp vec3 vc_dispersedRay(highp vec3 i, highp vec3 n, highp float c, highp float sin2, highp float ratio) {
    highp float eta = clamp(ratio, 0.5, 2.0);
    highp float k = 1.0 - eta * eta * sin2;
    if (k < 0.0) { return i + n * (2.0 * c); }
    return i * eta + n * (eta * c - sqrt(k));
}
// Zero input: a zero normal passes the ray on; a zero ray leaves along the normal; both zero give (0, 0, 1).
// Vector lengths up to 1e18; beyond that the squared length overflows.
void vc_dispersedRays(highp vec3 incident, highp vec3 normal, highp vec3 ratios,
                      out highp vec3 red, out highp vec3 green, out highp vec3 blue) {
    highp float ii = dot(incident, incident);
    highp float nn = dot(normal, normal);
    if (ii < 1e-20 || nn < 1e-20) {
        highp vec3 plain = vec3(0.0, 0.0, 1.0);
        if (ii >= 1e-20) { plain = incident / sqrt(ii); } else if (nn >= 1e-20) { plain = normal / sqrt(nn); }
        red = plain;
        green = plain;
        blue = plain;
        return;
    }
    highp vec3 i = incident / sqrt(ii);
    highp vec3 n = normal / sqrt(nn);
    highp float facing = dot(n, i);
    if (facing > 0.0) { n = -n; }
    highp float c = abs(facing);
    highp float sin2 = max(1.0 - c * c, 0.0);
    red = vc_dispersedRay(i, n, c, sin2, ratios.x);
    green = vc_dispersedRay(i, n, c, sin2, ratios.y);
    blue = vc_dispersedRay(i, n, c, sin2, ratios.z);
}
#endif
