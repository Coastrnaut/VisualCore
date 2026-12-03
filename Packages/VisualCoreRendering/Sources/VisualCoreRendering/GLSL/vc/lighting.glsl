// vc/lighting.glsl — VisualCore GLSL library: base lighting of lit experiences (feature R03-G02-05 T-R03G0205-006;
// FR-R03G0205-001; research D6; contracts/look.md). Hemisphere ambient (sky weight 0.5 + 0.5 n̂.z), Lambert key light,
// Blinn–Phong specular and the Rec. 709 luminance cap, in linear light. The CPU twin is LitShading
// (VisualCoreShaderSource), the reference for GPU parity within 2/255 per 8-bit channel; the zero guards are the
// twin's: a vector with squared length below 1e-20 normalises to vec3(0.0), and the specular is 0 when the normal,
// the view or the half vector is zero. Ranges are the twin's LitLight ranges (keyIntensity 0…4, ambient 0…1,
// specularPower 1…128, specularIntensity 0…1); this file does not clamp them. sRGB encoding is vc_srgbEncode of
// vc/color.glsl. Cost: base one sqrt; specular three sqrt and one pow; cap one division.
#ifndef VC_LIGHTING_GLSL
#define VC_LIGHTING_GLSL
// x / |x| when |x|² ≥ 1e-20, else vec3(0.0).
highp vec3 vc_litNormalize(highp vec3 x) {
    highp float lengthSquared = dot(x, x);
    return lengthSquared >= 1e-20 ? x / sqrt(lengthSquared) : vec3(0.0);
}
// ground + (sky − ground) · (0.5 + 0.5 n̂.z) + keyIntensity · max(n̂ · l̂, 0); toViewer is unused (the twin's call
// shape). keyLight may have any non-zero length.
highp vec3 vc_litBase(highp vec3 normal, highp vec3 toViewer, highp vec3 keyLight, highp float keyIntensity,
                     highp vec3 ambientSky, highp vec3 ambientGround) {
    highp vec3 n = vc_litNormalize(normal);
    highp vec3 l = vc_litNormalize(keyLight);
    highp vec3 ambient = ambientGround + (ambientSky - ambientGround) * (0.5 + 0.5 * n.z);
    return ambient + vec3(keyIntensity * max(dot(n, l), 0.0));
}
// specularIntensity · max(n̂ · ĥ, 0)^specularPower with ĥ = normalise(l̂ + v̂); 0 when n, v or h is zero.
highp float vc_litSpecular(highp vec3 normal, highp vec3 toViewer, highp vec3 keyLight, highp float specularPower,
                           highp float specularIntensity) {
    highp vec3 n = vc_litNormalize(normal);
    highp vec3 v = vc_litNormalize(toViewer);
    highp vec3 h = vc_litNormalize(vc_litNormalize(keyLight) + v);
    if (dot(n, n) < 1e-20 || dot(v, v) < 1e-20 || dot(h, h) < 1e-20) { return 0.0; }
    return specularIntensity * pow(max(dot(n, h), 0.0), specularPower);
}
// Rec. 709 relative luminance 0.2126 r + 0.7152 g + 0.0722 b of a linear colour.
highp float vc_litLuminance(highp vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}
// c · min(1, cap / max(luminance(c), 1e-5)): one factor for all channels, so the hue is kept.
highp vec3 vc_capLuminance(highp vec3 c, highp float cap) {
    return c * min(1.0, cap / max(vc_litLuminance(c), 1e-5));
}
#endif
