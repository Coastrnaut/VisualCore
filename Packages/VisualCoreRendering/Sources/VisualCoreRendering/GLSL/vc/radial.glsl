// vc/radial.glsl — VisualCore GLSL library: the radial gradient (feature R03-G05-05 T-R03G0505-005 (agent A);
// research D1; contracts/look.md). The port of RadialGradient.color(at:) (VisualCoreParameters): at distance q the
// colour is inner + (outer − inner) · t with t = clamp(q ÷ radius, 0, 1)^falloff; a base of 0 gives t = 0 so pow never
// sees a zero base. The uniforms come from RadialGradient.uniforms (inner, outer, shape = (radius, falloff)); the
// CPU construction refuses non-finite channels, channels outside 0 … 1 and a radius or falloff not above 0 (GLSL ES
// cannot test for NaN reliably). GPU parity with the CPU twin is 2/255 per 8-bit channel. Cost: one division and one
// pow. Deterministic. No includes. `vc_radialBackdropQ` (R03-G06-05 T-R03G0605-041) is the backdrop's q: the
// distance from the fragment to `centre` (pixels) over max(`halfDiagonal`, 1e-6), the twin of `RadialBackdropFrame`.
#ifndef VC_RADIAL_GLSL
#define VC_RADIAL_GLSL
highp vec3 vc_radialGradient(highp float q, highp vec3 inner, highp vec3 outer, highp float radius,
                             highp float falloff) {
    highp float base = clamp(q / radius, 0.0, 1.0);
    highp float t = base > 0.0 ? pow(base, falloff) : 0.0;
    return mix(inner, outer, t);
}
highp float vc_radialBackdropQ(highp vec2 fragCoord, highp vec2 centre, highp float halfDiagonal) {
    return distance(fragCoord, centre) / max(halfDiagonal, 1e-6);
}
#endif
