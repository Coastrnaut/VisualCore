// vc/surface.glsl — VisualCore GLSL library: emissive surface terms on the GPU (feature R03-F05 T-R03F05-004;
// contracts/shading-api.md, spec clarifications of 2026-12-01). Rim emission, two-beam thin-film iridescence sampled
// at 650/532/450 nm and the ghost-trail fade. The CPU twin is SurfaceShading (VisualCoreShaderSource), the reference
// for GPU parity within 2/255 per 8-bit channel. Inputs are clamped here (the twin refuses them instead):
// power 0.5…16, intensity 0…16; cosTheta 0…1, thicknessNm 100…1000, filmIndex 1.2…2.0;
// age ≥ 0, life ≥ 1e-6, curve 0.5…4.
// Cost: rim one pow and two inverse square roots; thin film one sqrt and three cos; ghost one pow.
#ifndef VC_SURFACE_GLSL
#define VC_SURFACE_GLSL
// intensity · pow(1 − clamp(dot(n̂, v̂), 0, 1), power); 0 when either input has zero length.
highp float vc_rimEmission(highp vec3 normal, highp vec3 toViewer, highp float power, highp float intensity) {
    if (dot(normal, normal) < 1e-20 || dot(toViewer, toViewer) < 1e-20) { return 0.0; }
    highp float p = clamp(power, 0.5, 16.0);
    highp float k = clamp(intensity, 0.0, 16.0);
    highp float facing = clamp(dot(normalize(normal), normalize(toViewer)), 0.0, 1.0);
    return k * pow(1.0 - facing, p);
}
// Per channel 0.5 · (1 − cos(4π · n · d · cosθt / λ)), λ = (650, 532, 450) nm,
// cosθt = sqrt(max(0, 1 − (1 − cos²θ) / n²)); each channel lies in 0…1.
highp vec3 vc_thinFilm(highp float cosTheta, highp float thicknessNm, highp float filmIndex) {
    highp float c = clamp(cosTheta, 0.0, 1.0);
    highp float d = clamp(thicknessNm, 100.0, 1000.0);
    highp float n = clamp(filmIndex, 1.2, 2.0);
    highp float cosT = sqrt(max(0.0, 1.0 - (1.0 - c * c) / (n * n)));
    highp float path = 4.0 * 3.14159265358979 * n * d * cosT;
    highp vec3 delta = vec3(path) / vec3(650.0, 532.0, 450.0);
    return 0.5 * (vec3(1.0) - cos(delta));
}
// pow(1 − clamp(age / life, 0, 1), curve): 1 at age 0, 0 at age ≥ life, non-increasing in age.
highp float vc_ghostFade(highp float age, highp float life, highp float curve) {
    highp float t = clamp(max(age, 0.0) / max(life, 1e-6), 0.0, 1.0);
    return pow(1.0 - t, clamp(curve, 0.5, 4.0));
}
#endif
