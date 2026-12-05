// vc/code.glsl — VisualCore GLSL library: the per-vertex part code (feature R03-G06-05 T-R03G0605-005 (agent A);
// research D1; contracts/look.md). The port of VertexCode.code(uvx:scale:) (VisualCoreScenes): a coded mesh holds
// uv.x = code ÷ scale, and the code is round(uvx · scale) clamped to 0 … scale − 1. floor(x + 0.5) rounds half up,
// the CPU rounds half away from zero; the two differ only at negative halves, which clamp to 0 either way. Coded
// copies only ever hold finite uv.x, so the CPU's non-finite rule has no GPU counterpart. Range: scale 2 … 256.
// GPU parity with the CPU twin is exact at every code of scales 8, 16 and 64 and at ±0.49 ÷ scale around each.
// Cost: one multiply, one floor and one clamp. Deterministic. No includes.
#ifndef VC_CODE_GLSL
#define VC_CODE_GLSL
int vc_vertexCode(highp float uvx, int scale) {
    return clamp(int(floor(uvx * float(scale) + 0.5)), 0, scale - 1);
}
#endif
