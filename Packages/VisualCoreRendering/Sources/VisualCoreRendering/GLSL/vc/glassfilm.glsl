// vc/glassfilm.glsl — VisualCore GLSL library: lit glass with a thin film at edge factor 1 (R03-G10-05 T-R03G1005-030,
// convergence round 1; FR-R03G1005-012). GLSL ES leaves pow(0, 0) undefined, so a game whose film edge power is 0
// (the film the same at every angle) cannot hand that power to `vc_glassColour`: a face-on fragment has 1 − cosθ = 0.
// Phase Prism, Polar Waveglass and Standing Wave Garden each called the shared glass without its film and added the
// film after it; this is that sum, term by term, the GPU twin of `GlassShading.colour(...)` with edgePower 0:
//   colour = vc_glassColour(tint, …, vec3(film.x, film.y, 0), 1) + vc_thinFilm(cosT, film.x, film.y) · share when
//   share > 0, with cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0, 1).
// `film` is (thickness nm, film index). Not capped (the caller caps it). Cost: one glass and at most one thin film.
#ifndef VC_GLASSFILM_GLSL
#define VC_GLASSFILM_GLSL
#include "vc/glass.glsl"
highp vec3 vc_glassFilmFlat(highp vec3 tint, highp float albedo, highp vec3 base, highp vec3 spec, highp vec3 n,
                            highp vec3 v, highp float rimPower, highp float rimIntensity, highp vec2 film,
                            highp float share) {
    highp vec3 glass = vc_glassColour(tint, albedo, base, spec, n, v, rimPower, rimIntensity,
                                      vec3(film.x, film.y, 0.0), 1.0);
    if (share > 0.0) {
        highp float cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0.0, 1.0);
        glass += vc_thinFilm(cosT, film.x, film.y) * share;
    }
    return glass;
}
#endif
