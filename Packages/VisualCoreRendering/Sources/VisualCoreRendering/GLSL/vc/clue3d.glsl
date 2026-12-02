// vc/clue3d.glsl — VisualCore GLSL library: non-colour clues on 3D surfaces (feature R03-F08 T-R03F08-009;
// FR-R03F08-009; spec clarification Q3; contracts/controls-api.md). Triplanar by the dominant normal axis: the
// dominant axis is the largest |n| component, ties broken in the order x, y, z; the object-space position is projected
// onto the two other axes (x dominant → (z, y), y dominant → (x, z), z dominant → (x, y)) and wrapped into the clue
// cell −1…1 (y up) by p = 2 · fract(q / cell) − 1, where vc_clueCoverage (vc/clue.glsl) is evaluated. The CPU twin is
// SurfaceClue (VisualCoreParameters), the reference for GPU parity within 2/255 per 8-bit channel. A cell size that
// is not > 0 gives the cell (0, 0) and coverage 0, as in the twin.
// Cost: one fract per axis plus vc_clueCoverage.
#ifndef VC_CLUE3D_GLSL
#define VC_CLUE3D_GLSL
#include "vc/clue.glsl"
// The clue-cell coordinate −1…1 of objectPos on the face whose dominant normal axis is that of `normal`.
highp vec2 vc_clueSurfaceCell(highp vec3 objectPos, highp vec3 normal, highp float cell) {
    if (!(cell > 0.0)) { return vec2(0.0); }
    highp vec3 a = abs(normal);
    highp vec2 q;
    if (a.x >= a.y && a.x >= a.z) {
        q = objectPos.zy;
    } else if (a.y >= a.z) {
        q = objectPos.xz;
    } else {
        q = objectPos.xy;
    }
    return 2.0 * fract(q / cell) - 1.0;
}
// Antialiased clue coverage 0…1 of `shape` × `pattern` at objectPos; `aa` is the soft-edge half width in cell units.
highp float vc_clueSurface(highp vec3 objectPos, highp vec3 normal, highp float cell, int shape, int pattern,
                           highp float aa) {
    if (!(cell > 0.0)) { return 0.0; }
    return vc_clueCoverage(vc_clueSurfaceCell(objectPos, normal, cell), shape, pattern, aa);
}
#endif
