// vc/glass.glsl — VisualCore GLSL library: the lit glass of Color Alchemy Spires and Gradient Locksmith (R03-G06-05
// T-R03G0605-040, convergence round 3; contracts/look.md). GPU twin of `GlassShading.tint(white:colour:share:)` and
// `GlassShading.colour(...)` (VisualCoreShaderSource), term by term:
//   tint = white + (hue - white) * share;
//   colour = tint * albedo * base + spec + tint * vc_rimEmission(n, v, rimPower, rimIntensity) + sheen, with
//   sheen = vc_thinFilm(cosT, film.x, film.y) * (film.z * pow(1 - cosT, edgePower)) when film.z > 0, else 0, and
//   cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0, 1).
// `film` is (thickness nm, film index, strength). The colour is not capped (the caller caps it, after any extra
// term). Cost: two normalisations, one rim, at most one thin film and one pow. Deterministic.
#ifndef VC_GLASS_GLSL
#define VC_GLASS_GLSL
#include "vc/lighting.glsl"
#include "vc/surface.glsl"
highp vec3 vc_glassTint(highp vec3 white, highp vec3 hue, highp float share) {
    return white + (hue - white) * share;
}
highp vec3 vc_glassColour(highp vec3 tint, highp float albedo, highp vec3 base, highp vec3 spec, highp vec3 n,
                          highp vec3 v, highp float rimPower, highp float rimIntensity, highp vec3 film,
                          highp float edgePower) {
    highp float cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0.0, 1.0);
    highp vec3 sheen = film.z > 0.0
        ? vc_thinFilm(cosT, film.x, film.y) * (film.z * pow(1.0 - cosT, edgePower)) : vec3(0.0);
    return tint * albedo * base + spec + tint * vc_rimEmission(n, v, rimPower, rimIntensity) + sheen;
}
#endif
