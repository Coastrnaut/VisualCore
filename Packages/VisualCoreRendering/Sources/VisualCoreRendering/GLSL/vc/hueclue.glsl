// vc/hueclue.glsl — VisualCore GLSL library: the colour-free clue of a hue step on a 3D surface (feature R03-G03-07
// T-R03G0307-005; FR-R03G0307-008; research D2; contracts/guide.md §VisualCoreRendering). A wheel step s (any value)
// rounds to the hue step k = floor(s + 0.5) mod 12 (0 … 11, a negative remainder wrapped). The step's glyph (HueStep
// of VisualCoreMath: shape k ÷ 3, marks k mod 3 + 1) picks the ClueShape rawValue (glyph shape 0 circle → 0,
// 1 triangle → 2, 2 square → 1, 3 diamond → 3) and the CluePattern rawValue (1 mark solid → 0, 2 stripes → 1,
// 3 dots → 2); the coverage is vc_clueSurface (vc/clue3d.glsl) of that pair. The CPU twin is HueGlyphClue
// (VisualCoreParameters), the reference for GPU parity within 2/255 per 8-bit channel (HueClueParityTests).
// Cost: one floor and one mod plus vc_clueSurface.
#ifndef VC_HUECLUE_GLSL
#define VC_HUECLUE_GLSL
#include "vc/clue3d.glsl"
// The hue step 0 … 11 of wheelStep: floor(wheelStep + 0.5) modulo 12, a negative remainder wrapped into 0 … 11.
int vc_hueClueStep(highp float wheelStep) {
    highp float k = mod(floor(wheelStep + 0.5), 12.0);
    if (k < 0.0) { k += 12.0; }
    int step = int(k + 0.5);
    return step >= 12 ? step - 12 : step;
}
// The ClueShape rawValue of hue step `step` (0 … 11): glyph shape step ÷ 3 mapped 0 → 0, 1 → 2, 2 → 1, 3 → 3.
int vc_hueClueShape(int step) {
    int glyph = step / 3;
    if (glyph == 1) { return 2; }
    if (glyph == 2) { return 1; }
    if (glyph == 3) { return 3; }
    return 0;
}
// The CluePattern rawValue of hue step `step` (0 … 11): marks step mod 3 + 1 mapped 1 → 0, 2 → 1, 3 → 2.
int vc_hueCluePattern(int step) {
    return step - (step / 3) * 3;
}
// Antialiased coverage 0…1 of the clue of wheelStep's hue step at objectPos; `aa` is the soft-edge half width in
// clue-cell units. A cell size that is not > 0, or a non-finite wheelStep, gives 0, as in the twin.
highp float vc_hueClueSurface(highp vec3 objectPos, highp vec3 normal, highp float cell, highp float wheelStep,
                              highp float aa) {
    if (!(abs(wheelStep) <= 3.4e38)) { return 0.0; }
    int step = vc_hueClueStep(wheelStep);
    return vc_clueSurface(objectPos, normal, cell, vc_hueClueShape(step), vc_hueCluePattern(step), aa);
}
#endif
